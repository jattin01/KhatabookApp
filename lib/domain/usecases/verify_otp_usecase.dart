import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/entities/auth_session_entity.dart';
import 'package:hisabwalla/domain/repositories/auth_repository.dart';
import 'package:dartz/dartz.dart';

/// Verifies the OTP and returns the resulting auth session.
class VerifyOtpUseCase {
  /// Creates the use case.
  VerifyOtpUseCase(this._repository);

  final AuthRepository _repository;

  /// Executes the use case.
  Future<Either<Failure, AuthSessionEntity>> call({
    required String phone,
    required String otp,
  }) {
    return _repository.verifyOtp(phone: phone, otp: otp);
  }
}
