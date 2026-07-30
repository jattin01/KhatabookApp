class OtpVerifyResponseModel {
  const OtpVerifyResponseModel({
    required this.message,
    required this.verified,
    required this.accessToken,
    required this.tokenType,
    required this.userId,
    required this.isNewUser,
    required this.hasBusiness,
    this.businessId,
    this.businessName,
  });

  final String message;
  final bool verified;
  final String accessToken;
  final String tokenType;
  final int userId;
  final bool isNewUser;

  /// True when the user already has a completed business profile on the server.
  final bool hasBusiness;
  final int? businessId;
  final String? businessName;

  factory OtpVerifyResponseModel.fromJson(Map<String, Object?> json) {
    return OtpVerifyResponseModel(
      message: json['message'] as String,
      verified: json['verified'] as bool,
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String,
      userId: (json['user_id'] as num).toInt(),
      isNewUser: json['is_new_user'] as bool,
      hasBusiness: json['has_business'] as bool? ?? false,
      businessId: (json['business_id'] as num?)?.toInt(),
      businessName: json['business_name'] as String?,
    );
  }
}
