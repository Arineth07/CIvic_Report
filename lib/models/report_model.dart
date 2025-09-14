/// Report model for civic issues with local database and Supabase synchronization
class ReportModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String status;
  final double latitude;
  final double longitude;
  final String? address;
  final String? imageUrl;
  final String? localImagePath;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? assignedToUserId;
  final DateTime? completedAt;
  final String? rejectionReason;
  final int upvotes;
  final bool isSynced;
  final String? aiDescription;
  final int priority; // 1-5, where 5 is highest priority
  
  ReportModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.latitude,
    required this.longitude,
    this.address,
    this.imageUrl,
    this.localImagePath,
    required this.createdAt,
    this.updatedAt,
    this.assignedToUserId,
    this.completedAt,
    this.rejectionReason,
    this.upvotes = 0,
    this.isSynced = false,
    this.aiDescription,
    this.priority = 1,
  });
  
  /// Create ReportModel from JSON (from Supabase or local database)
  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      status: json['status'] as String,
      latitude: json['latitude'] as double,
      longitude: json['longitude'] as double,
      address: json['address'] as String?,
      imageUrl: json['image_url'] as String?,
      localImagePath: json['local_image_path'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String) 
          : null,
      assignedToUserId: json['assigned_to_user_id'] as String?,
      completedAt: json['completed_at'] != null 
          ? DateTime.parse(json['completed_at'] as String) 
          : null,
      rejectionReason: json['rejection_reason'] as String?,
      upvotes: json['upvotes'] as int? ?? 0,
      isSynced: json['is_synced'] as bool? ?? false,
      aiDescription: json['ai_description'] as String?,
      priority: json['priority'] as int? ?? 1,
    );
  }
  
  /// Convert ReportModel to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'category': category,
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'image_url': imageUrl,
      'local_image_path': localImagePath,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'assigned_to_user_id': assignedToUserId,
      'completed_at': completedAt?.toIso8601String(),
      'rejection_reason': rejectionReason,
      'upvotes': upvotes,
      'is_synced': isSynced,
      'ai_description': aiDescription,
      'priority': priority,
    };
  }
  
  /// Convert to JSON for Supabase (excludes local-only fields)
  Map<String, dynamic> toSupabaseJson() {
    final json = toJson();
    json.remove('local_image_path');
    json.remove('is_synced');
    return json;
  }
  
  /// Create a copy of ReportModel with updated fields
  ReportModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? status,
    double? latitude,
    double? longitude,
    String? address,
    String? imageUrl,
    String? localImagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? assignedToUserId,
    DateTime? completedAt,
    String? rejectionReason,
    int? upvotes,
    bool? isSynced,
    String? aiDescription,
    int? priority,
  }) {
    return ReportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      status: status ?? this.status,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      imageUrl: imageUrl ?? this.imageUrl,
      localImagePath: localImagePath ?? this.localImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedToUserId: assignedToUserId ?? this.assignedToUserId,
      completedAt: completedAt ?? this.completedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      upvotes: upvotes ?? this.upvotes,
      isSynced: isSynced ?? this.isSynced,
      aiDescription: aiDescription ?? this.aiDescription,
      priority: priority ?? this.priority,
    );
  }
  
  /// Get status color based on current status
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'reported':
      case 'new':
        return '#FFA726'; // Orange
      case 'assigned':
        return '#42A5F5'; // Blue
      case 'in_progress':
        return '#66BB6A'; // Green
      case 'completed':
        return '#4CAF50'; // Dark Green
      case 'rejected':
        return '#EF5350'; // Red
      default:
        return '#9E9E9E'; // Grey
    }
  }
  
  /// Get human-readable status text
  String get statusText {
    switch (status.toLowerCase()) {
      case 'reported':
        return 'Reported';
      case 'new':
        return 'New';
      case 'assigned':
        return 'Assigned';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }
  
  /// Check if report can be edited by user
  bool get canBeEdited {
    return status == 'reported' || status == 'new';
  }
  
  /// Check if report is complete
  bool get isCompleted {
    return status == 'completed';
  }
  
  @override
  String toString() {
    return 'ReportModel(id: $id, title: $title, status: $status, category: $category)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
