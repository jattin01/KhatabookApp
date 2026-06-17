import 'package:hisabwalla/domain/entities/user_entity.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.phone,
    this.businessName,
    this.businessId,
    this.businessLocation,
    this.shopType,
    this.whatsappRemindersEnabled = true,
  });

  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final String? phone;
  final String? businessName;
  final int? businessId;
  final String? businessLocation;
  final String? shopType;
  final bool whatsappRemindersEnabled;

  factory UserModel.fromJson(Map<String, Object?> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      businessName: json['businessName'] as String?,
      businessId: json['businessId'] as int?,
    );
  }

  factory UserModel.fromProfileJson(Map<String, Object?> json) {
    return UserModel(
      id: '',
      name: json['owner_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      businessName: json['business_name'] as String?,
      businessLocation: json['business_location'] as String?,
      shopType: json['shop_type'] as String?,
      whatsappRemindersEnabled:
          json['whatsapp_reminders_enabled'] as bool? ?? true,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'businessName': businessName,
      'businessId': businessId,
    };
  }

  UserEntity toEntity() {
    return UserEntity(
      id: id,
      name: name,
      email: email,
      avatarUrl: avatarUrl,
      phone: phone,
      businessName: businessName,
      businessLocation: businessLocation,
      shopType: shopType,
      whatsappRemindersEnabled: whatsappRemindersEnabled,
    );
  }
}
