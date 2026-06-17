import 'package:hisabwalla/core/errors/app_exception.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/data/datasources/remote/detail_remote_datasource.dart';
import 'package:hisabwalla/data/models/detail_model.dart';
import 'package:hisabwalla/domain/entities/detail_entity.dart';
import 'package:hisabwalla/domain/repositories/detail_repository.dart';
import 'package:dartz/dartz.dart';

/// Detail repository implementation.
class DetailRepositoryImpl implements DetailRepository {
  /// Creates the repository.
  DetailRepositoryImpl(this._remoteDataSource);

  final DetailRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, DetailEntity>> fetchDetail(String id) async {
    try {
      final response = await _remoteDataSource.fetchDetail(id);
      return Right(response.toEntity());
    } on AppException catch (exception) {
      return Left(mapExceptionToFailure(exception));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}
