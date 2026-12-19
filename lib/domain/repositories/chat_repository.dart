import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/entities/chat_customer_candidate.dart';
import 'package:hisabwalla/domain/entities/chat_transaction_entity.dart';
import 'package:hisabwalla/domain/entities/inventory_action_product.dart';
import 'package:hisabwalla/domain/entities/muril_analysis.dart';
import 'package:dartz/dartz.dart';
import 'package:hisabwalla/domain/entities/product_option_group.dart';

/// Return record for all chat operations.
typedef ChatResult = ({
  String reply,
  String? audioUrl,
  List<ChatTransactionEntity> transactions,
  String? confidence,
  String? clarificationNeeded,
  List<ChatCustomerCandidate> customerCandidates,
  Map<String, dynamic>? pendingTransaction,
  MurilAnalysis? murilAnalysis,
  TransactionDraftEntity? transactionDraft,
  List<InventoryActionProduct> inventoryActionNeeded,
  List<ProductOptionGroup> productOptions,
});

/// Contract for chat operations.
abstract interface class ChatRepository {
  Future<Either<Failure, ChatResult>> sendMessage({required String message});

  /// Turns a voice recording into text for the user to review and send.
  Future<Either<Failure, String>> transcribeAudio({required String audioPath});

  Future<Either<Failure, ChatResult>> confirmCustomer({
    int? customerId,
    String? customerName,
    String? customerPhone,
    required Map<String, dynamic> pendingTransaction,
  });

  Future<Either<Failure, ChatResult>> confirmTransaction({
    required Map<String, dynamic> pendingTransaction,
    int? customerId,
    String? customerName,
    String? customerPhone,
  });

  /// Adds a not-found product to the inventory catalog and resumes the pending
  /// transaction.
  Future<Either<Failure, ChatResult>> addToInventory({
    required String productName,
    required double pricePerUnit,
    required String unit,
    required double quantity,
    required Map<String, dynamic> pendingTransaction,
  });

  /// Skips one or more not-found products and resumes the pending transaction.
  Future<Either<Failure, ChatResult>> skipProduct({
    required List<String> productNames,
    required Map<String, dynamic> pendingTransaction,
  });
}
