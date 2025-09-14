/// Task model for managing nearby tasks and completion tracking
class TaskModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String type; // 'nearby', 'volunteer', 'community', 'maintenance'
  final String status; // 'available', 'assigned', 'in_progress', 'completed', 'expired'
  final String? assignedToUserId;
  final double latitude;
  final double longitude;
  final String? address;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final double? reward; // Points or monetary reward
  final String? imageUrl;
  final String? localImagePath;
  final int priority; // 1-5, where 5 is highest priority
  final int estimatedTimeMinutes; // Estimated completion time
  final List<String> requiredSkills; // Skills needed for task
  final bool isSynced;
  final String? completionProofUrl; // Image proof of completion
  final double? completionLatitude; // Where task was completed
  final double? completionLongitude;
  final String? completionNotes;
  
  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type,
    required this.status,
    this.assignedToUserId,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.createdAt,
    this.updatedAt,
    this.dueDate,
    this.completedAt,
    this.reward,
    this.imageUrl,
    this.localImagePath,
    this.priority = 1,
    this.estimatedTimeMinutes = 30,
    this.requiredSkills = const [],
    this.isSynced = false,
    this.completionProofUrl,
    this.completionLatitude,
    this.completionLongitude,
    this.completionNotes,
  });
  
  /// Create TaskModel from JSON
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      type: json['type'] as String,
      status: json['status'] as String,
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
      completedAt: json['completed_at'] != null 
          ? DateTime.parse(json['completed_at'] as String) 
          : null,
      reward: json['reward'] as double?,
      imageUrl: json['image_url'] as String?,
      localImagePath: json['local_image_path'] as String?,
      priority: json['priority'] as int? ?? 1,
      estimatedTimeMinutes: json['estimated_time_minutes'] as int? ?? 30,
      requiredSkills: (json['required_skills'] as List<dynamic>?)?.cast<String>() ?? [],
      isSynced: json['is_synced'] as bool? ?? false,
      completionProofUrl: json['completion_proof_url'] as String?,
      completionLatitude: json['completion_latitude'] as double?,
      completionLongitude: json['completion_longitude'] as double?,
      completionNotes: json['completion_notes'] as String?,
    );
  }
  
  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'type': type,
      'status': status,
      'assigned_to_user_id': assignedToUserId,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'reward': reward,
      'image_url': imageUrl,
      'local_image_path': localImagePath,
      'priority': priority,
      'estimated_time_minutes': estimatedTimeMinutes,
      'required_skills': requiredSkills,
      'is_synced': isSynced,
      'completion_proof_url': completionProofUrl,
      'completion_latitude': completionLatitude,
      'completion_longitude': completionLongitude,
      'completion_notes': completionNotes,
    };
  }
  
  /// Create copy with updated fields
  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? type,
    String? status,
    String? assignedToUserId,
    double? latitude,
    double? longitude,
    String? address,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    DateTime? completedAt,
    double? reward,
    String? imageUrl,
    String? localImagePath,
    int? priority,
    int? estimatedTimeMinutes,
    List<String>? requiredSkills,
    bool? isSynced,
    String? completionProofUrl,
    double? completionLatitude,
    double? completionLongitude,
    String? completionNotes,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      type: type ?? this.type,
      status: status ?? this.status,
      assignedToUserId: assignedToUserId ?? this.assignedToUserId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      reward: reward ?? this.reward,
      imageUrl: imageUrl ?? this.imageUrl,
      localImagePath: localImagePath ?? this.localImagePath,
      priority: priority ?? this.priority,
      estimatedTimeMinutes: estimatedTimeMinutes ?? this.estimatedTimeMinutes,
      requiredSkills: requiredSkills ?? this.requiredSkills,
      isSynced: isSynced ?? this.isSynced,
      completionProofUrl: completionProofUrl ?? this.completionProofUrl,
      completionLatitude: completionLatitude ?? this.completionLatitude,
      completionLongitude: completionLongitude ?? this.completionLongitude,
      completionNotes: completionNotes ?? this.completionNotes,
    );
  }
  
  /// Get status color
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'available':
        return '#4CAF50'; // Green
      case 'assigned':
        return '#2196F3'; // Blue
      case 'in_progress':
        return '#FF9800'; // Orange
      case 'completed':
        return '#8BC34A'; // Light Green
      case 'expired':
        return '#F44336'; // Red
      default:
        return '#9E9E9E'; // Grey
    }
  }
  
  /// Get status text
  String get statusText {
    switch (status.toLowerCase()) {
      case 'available':
        return 'Available';
      case 'assigned':
        return 'Assigned';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'expired':
        return 'Expired';
      default:
        return 'Unknown';
    }
  }
  
  /// Get type text
  String get typeText {
    switch (type.toLowerCase()) {
      case 'nearby':
        return 'Nearby Task';
      case 'volunteer':
        return 'Volunteer Work';
      case 'community':
        return 'Community Task';
      case 'maintenance':
        return 'Maintenance';
      default:
        return 'Task';
    }
  }
  
  /// Check if task can be assigned
  bool get canBeAssigned {
    return status == 'available' && (dueDate == null || DateTime.now().isBefore(dueDate!));
  }
  
  /// Check if task is overdue
  bool get isOverdue {
    if (dueDate == null) return false;
    return DateTime.now().isAfter(dueDate!) && status != 'completed';
  }
  
  /// Check if task is completed
  bool get isCompleted {
    return status == 'completed';
  }
  
  /// Get estimated time text
  String get estimatedTimeText {
    if (estimatedTimeMinutes < 60) {
      return '$estimatedTimeMinutes min';
    } else {
      final hours = estimatedTimeMinutes ~/ 60;
      final minutes = estimatedTimeMinutes % 60;
      if (minutes == 0) {
        return '${hours}h';
      } else {
        return '${hours}h ${minutes}m';
      }
    }
  }
  
  @override
  String toString() {
    return 'TaskModel(id: $id, title: $title, status: $status, type: $type)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
