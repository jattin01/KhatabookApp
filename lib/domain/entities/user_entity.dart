import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.phone,
    this.businessName,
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
  final String? businessLocation;
  final String? shopType;
  final bool whatsappRemindersEnabled;

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        avatarUrl,
        phone,
        businessName,
        businessLocation,
        shopType,
        whatsappRemindersEnabled,
      ];
}
