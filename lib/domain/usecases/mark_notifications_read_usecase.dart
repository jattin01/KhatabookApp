import 'package:dartz/dartz.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/notification_repository.dart';

class MarkNotificationsReadUseCase {
  const MarkNotificationsReadUseCase(this._repository);

  final NotificationRepository _repository;

  Future<Either<Failure, Unit>> call() => _repository.markAllRead();
}
