import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

/// Adds a product not found in inventory to the catalog and resumes the
/// pending transaction (Bug 3 — inline inventory add).
class AddToInventoryUseCase {
  AddToInventoryUseCase(this._chatRepository);

  final ChatRepository _chatRepository;

  Future<Either<Failure, ChatResult>> call(AddToInventoryParams params) =>
      _chatRepository.addToInventory(
        productName: params.productName,
        pricePerUnit: params.pricePerUnit,
        unit: params.unit,
        quantity: params.quantity,
        pendingTransaction: params.pendingTransaction,
      );
}

/// Parameters for [AddToInventoryUseCase].
class AddToInventoryParams extends Equatable {
  const AddToInventoryParams({
    required this.productName,
    required this.pricePerUnit,
    required this.unit,
    required this.quantity,
    required this.pendingTransaction,
  });

  final String productName;
  final double pricePerUnit;
  final String unit;
  final double quantity;
  final Map<String, dynamic> pendingTransaction;

  @override
  List<Object?> get props =>
      [productName, pricePerUnit, unit, quantity, pendingTransaction];
}
