import 'package:dartz/dartz.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/entities/notification_entity.dart';

abstract class NotificationRepository {
  Future<Either<Failure, (List<NotificationEntity>, int)>> fetchNotifications();
  Future<Either<Failure, Unit>> markAllRead();
}
