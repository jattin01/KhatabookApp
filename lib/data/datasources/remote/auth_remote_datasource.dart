import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/errors/app_exception.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:hisabwalla/data/models/otp_verify_response_model.dart';
import 'package:hisabwalla/data/models/profile_setup_response_model.dart';
import 'package:hisabwalla/data/models/user_model.dart';
import 'package:dio/dio.dart';

/// Remote auth datasource that talks to the backend API.
class AuthRemoteDataSource {
  /// Creates the datasource.
  AuthRemoteDataSource(this._dioClient);

  final DioClient _dioClient;

  /// Verifies a Firebase-issued ID token for [phone].
  ///
  /// The backend validates the Firebase ID token and returns the app's own
  /// access token along with the user's registration status.
  Future<OtpVerifyResponseModel> verifyOtp({
    required String phone,
    required String firebaseIdToken,
  }) async {
    try {
      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        ApiEndpoints.verifyOtp,
        data: {
          'phone_number': phone,
          'firebase_id_token': firebaseIdToken,
          'purpose': 'login',
        },
      );

      final Map<String, dynamic>? data = response.data;
      if (data == null) {
        throw const ServerException('Empty response from server');
      }

      return OtpVerifyResponseModel.fromJson(data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Calls POST /api/v1/profile/setup to save full name and business name.
  ///
  /// Requires a valid Bearer token in the [Authorization] header — the
  /// [_AuthInterceptor] inside [DioClient] attaches it automatically from
  /// local storage.
  Future<UserModel> setupProfile({
    required String fullName,
    required String businessName,
    String? location,
    String shopType = 'general',
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'full_name': fullName,
        'business_name': businessName,
        'user_type': 'business',
        'shop_type': shopType,
      };
      if (location != null && location.trim().isNotEmpty) {
        payload['location'] = location.trim();
      }

      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        ApiEndpoints.profileSetup,
        data: payload,
      );

      final Map<String, dynamic>? data = response.data;
      if (data == null) {
        throw const ServerException('Empty response from server');
      }

      final model = ProfileSetupResponseModel.fromJson(data);
      return UserModel(
        id: model.userId.toString(),
        name: model.fullName,
        email: '',
        businessName: model.businessName,
        businessId: model.businessId,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
