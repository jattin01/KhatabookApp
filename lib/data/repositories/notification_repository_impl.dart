import 'package:dartz/dartz.dart';
import 'package:hisabwalla/core/errors/app_exception.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/data/datasources/remote/notification_remote_datasource.dart';
import 'package:hisabwalla/domain/entities/notification_entity.dart';
import 'package:hisabwalla/domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  const NotificationRepositoryImpl(this._remoteDataSource);

  final NotificationRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, (List<NotificationEntity>, int)>>
      fetchNotifications() async {
    try {
      final model = await _remoteDataSource.fetchNotifications();
      final entities =
          model.items.map((item) => item.toEntity()).toList(growable: false);
      return Right((entities, model.unreadCount));
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> markAllRead() async {
    try {
      await _remoteDataSource.markAllRead();
      return const Right(unit);
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}
