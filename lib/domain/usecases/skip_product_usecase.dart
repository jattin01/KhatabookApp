import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

/// Skips one or more products not found in inventory and resumes the pending
/// transaction (Bug 3 — inline inventory skip).
class SkipProductUseCase {
  SkipProductUseCase(this._chatRepository);

  final ChatRepository _chatRepository;

  Future<Either<Failure, ChatResult>> call(SkipProductParams params) =>
      _chatRepository.skipProduct(
        productNames: params.productNames,
        pendingTransaction: params.pendingTransaction,
      );
}

/// Parameters for [SkipProductUseCase].
class SkipProductParams extends Equatable {
  const SkipProductParams({
    required this.productNames,
    required this.pendingTransaction,
  });

  final List<String> productNames;
  final Map<String, dynamic> pendingTransaction;

  @override
  List<Object?> get props => [productNames, pendingTransaction];
}
