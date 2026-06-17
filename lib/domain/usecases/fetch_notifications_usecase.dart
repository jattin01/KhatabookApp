import 'package:dartz/dartz.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/entities/notification_entity.dart';
import 'package:hisabwalla/domain/repositories/notification_repository.dart';

class FetchNotificationsUseCase {
  const FetchNotificationsUseCase(this._repository);

  final NotificationRepository _repository;

  Future<Either<Failure, (List<NotificationEntity>, int)>> call() =>
      _repository.fetchNotifications();
}
