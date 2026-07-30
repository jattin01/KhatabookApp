import 'package:firebase_auth/firebase_auth.dart';
import 'package:hisabwalla/core/errors/app_exception.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/core/services/firebase_auth_service.dart';
import 'package:hisabwalla/data/datasources/local/app_local_datasource.dart';
import 'package:hisabwalla/data/datasources/remote/auth_remote_datasource.dart';
import 'package:hisabwalla/data/models/user_model.dart';
import 'package:hisabwalla/domain/entities/auth_session_entity.dart';
import 'package:hisabwalla/domain/repositories/auth_repository.dart';
import 'package:dartz/dartz.dart';

/// Authentication repository implementation.
class AuthRepositoryImpl implements AuthRepository {
  /// Creates the repository.
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AppLocalDataSource localDataSource,
    required FirebaseAuthService firebaseAuthService,
  })  : _remoteDataSource = remoteDataSource,
        _localDataSource = localDataSource,
        _firebaseAuthService = firebaseAuthService;

  final AuthRemoteDataSource _remoteDataSource;
  final AppLocalDataSource _localDataSource;
  final FirebaseAuthService _firebaseAuthService;

  @override
  Future<Either<Failure, AuthSessionEntity>> getCurrentSession() async {
    try {
      final bool hasSession = _localDataSource.hasSession();
      final currentUser = _localDataSource.getCurrentUser();
      if (!hasSession || currentUser == null) {
        return const Right(
          AuthSessionEntity(status: AuthStatus.unauthenticated),
        );
      }
      // A session exists but businessId is null → profile setup was never
      // completed (e.g. app closed before finishing business setup).
      final bool profileComplete = currentUser.businessId != null;
      return Right(
        AuthSessionEntity(
          status: profileComplete
              ? AuthStatus.authenticated
              : AuthStatus.needsBusinessSetup,
          user: currentUser.toEntity(),
        ),
      );
    } on AppException catch (exception) {
      return Left(mapExceptionToFailure(exception));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> sendOtp({required String phone}) async {
    try {
      await _firebaseAuthService.sendOtp('+91$phone');
      return right(unit);
    } on FirebaseAuthException catch (e) {
      return Left(ServerFailure(_mapFirebaseError(e)));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, AuthSessionEntity>> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    try {
      final firebaseIdToken = await _firebaseAuthService.verifyOtp(otp);
      final result = await _remoteDataSource.verifyOtp(
        phone: phone,
        firebaseIdToken: firebaseIdToken,
      );
      final user = UserModel(
        id: result.userId.toString(),
        name: phone,
        email: '',
        avatarUrl: null,
        businessId: result.businessId,
        businessName: result.businessName,
      );
      await _localDataSource.saveSession(
        accessToken: result.accessToken,
        refreshToken: '',
        user: user,
      );
      // Use server-authoritative has_business flag — covers both new users
      // and returning users who never completed business setup.
      final AuthStatus status = result.hasBusiness
          ? AuthStatus.authenticated
          : AuthStatus.needsBusinessSetup;
      return Right(
        AuthSessionEntity(status: status, user: user.toEntity()),
      );
    } on FirebaseAuthException catch (e) {
      return Left(ServerFailure(_mapFirebaseError(e)));
    } on AppException catch (exception) {
      return Left(mapExceptionToFailure(exception));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, AuthSessionEntity>> setupBusiness({
    required String fullName,
    required String businessName,
    String? location,
    String shopType = 'general',
  }) async {
    try {
      final accessToken = _localDataSource.currentAccessToken ?? '';
      final updatedUser = await _remoteDataSource.setupProfile(
        fullName: fullName,
        businessName: businessName,
        location: location,
        shopType: shopType,
      );
      await _localDataSource.saveSession(
        accessToken: accessToken,
        refreshToken: '',
        user: updatedUser,
      );
      return Right(
        AuthSessionEntity(
          status: AuthStatus.authenticated,
          user: updatedUser.toEntity(),
        ),
      );
    } on AppException catch (exception) {
      return Left(mapExceptionToFailure(exception));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _localDataSource.clearSession();
      return right(unit);
    } on AppException catch (exception) {
      return Left(mapExceptionToFailure(exception));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-phone-number' =>
        'Invalid phone number. Please check and try again.',
      'quota-exceeded' => 'SMS quota exceeded. Please try again later.',
      'invalid-verification-code' =>
        'Incorrect OTP. Please check and try again.',
      'session-expired' => 'OTP expired. Please request a new one.',
      'too-many-requests' => 'Too many requests. Please wait and try again.',
      'network-request-failed' =>
        'Network error. Please check your connection.',
      _ => e.message ?? 'Authentication failed. Please try again.',
    };
  }
}
