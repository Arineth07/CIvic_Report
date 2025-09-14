/// User model for local database and Supabase synchronization
class UserModel {
  final String id;
  final String phone;
  final String? name;
  final String? email;
  final String role;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isVerified;
  final String? profileImageUrl;
  final String? address;
  final double? latitude;
  final double? longitude;
  
  UserModel({
    required this.id,
    required this.phone,
    this.name,
    this.email,
    required this.role,
    required this.createdAt,
    this.updatedAt,
    this.isVerified = false,
    this.profileImageUrl,
    this.address,
    this.latitude,
    this.longitude,
  });
  
  /// Create UserModel from JSON (from Supabase or local database)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      phone: json['phone'] as String,
      name: json['name'] as String?,
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'citizen',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String) 
          : null,
      isVerified: json['is_verified'] as bool? ?? false,
      profileImageUrl: json['profile_image_url'] as String?,
      address: json['address'] as String?,
      latitude: json['latitude'] as double?,
      longitude: json['longitude'] as double?,
    );
  }
  
  /// Convert UserModel to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'name': name,
      'email': email,
      'role': role,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'is_verified': isVerified,
      'profile_image_url': profileImageUrl,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
  
  /// Create a copy of UserModel with updated fields
  UserModel copyWith({
    String? id,
    String? phone,
    String? name,
    String? email,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isVerified,
    String? profileImageUrl,
    String? address,
    double? latitude,
    double? longitude,
  }) {
    return UserModel(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isVerified: isVerified ?? this.isVerified,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
  
  @override
  String toString() {
    return 'UserModel(id: $id, phone: $phone, name: $name, role: $role)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
