import 'package:hisabwalla/domain/entities/chat_customer_candidate.dart';
import 'package:hisabwalla/domain/entities/chat_message_entity.dart';
import 'package:hisabwalla/domain/entities/inventory_action_product.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:hisabwalla/domain/usecases/add_to_inventory_usecase.dart';
import 'package:hisabwalla/domain/usecases/confirm_customer_usecase.dart';
import 'package:hisabwalla/domain/usecases/confirm_transaction_usecase.dart';
import 'package:hisabwalla/domain/usecases/send_message_usecase.dart';
import 'package:hisabwalla/domain/usecases/skip_product_usecase.dart';
import 'package:hisabwalla/domain/usecases/transcribe_audio_usecase.dart';
import 'package:hisabwalla/core/errors/failure.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'business_assistant_event.dart';
part 'business_assistant_state.dart';

/// Manages the Business Assistant chat conversation.
class BusinessAssistantBloc
    extends Bloc<BusinessAssistantEvent, BusinessAssistantState> {
  BusinessAssistantBloc({
    required SendMessageUseCase sendMessageUseCase,
    required TranscribeAudioUseCase transcribeAudioUseCase,
    required ConfirmCustomerUseCase confirmCustomerUseCase,
    required ConfirmTransactionUseCase confirmTransactionUseCase,
    required AddToInventoryUseCase addToInventoryUseCase,
    required SkipProductUseCase skipProductUseCase,
  })  : _sendMessageUseCase = sendMessageUseCase,
        _transcribeAudioUseCase = transcribeAudioUseCase,
        _confirmCustomerUseCase = confirmCustomerUseCase,
        _confirmTransactionUseCase = confirmTransactionUseCase,
        _addToInventoryUseCase = addToInventoryUseCase,
        _skipProductUseCase = skipProductUseCase,
        super(const BusinessAssistantState(messages: <ChatMessageEntity>[])) {
    on<BusinessAssistantStarted>(_onStarted);
    on<BusinessAssistantMessageSent>(_onMessageSent);
    on<BusinessAssistantAudioRecorded>(_onAudioRecorded);
    on<BusinessAssistantCustomerPicked>(_onCustomerPicked);
    on<BusinessAssistantCustomerSelected>(_onCustomerSelected);
    on<BusinessAssistantPhoneSubmitted>(_onPhoneSubmitted);
    on<BusinessAssistantClarificationCancelled>(_onClarificationCancelled);
    on<BusinessAssistantOtherCustomerRequested>(_onOtherCustomerRequested);
    on<BusinessAssistantDraftConfirmed>(_onDraftConfirmed);
    on<BusinessAssistantDraftCancelled>(_onDraftCancelled);
    on<BusinessAssistantInventoryAdded>(_onInventoryAdded);
    on<BusinessAssistantProductSkipped>(_onProductSkipped);
  }

  final SendMessageUseCase _sendMessageUseCase;
  final TranscribeAudioUseCase _transcribeAudioUseCase;
  final ConfirmCustomerUseCase _confirmCustomerUseCase;
  final ConfirmTransactionUseCase _confirmTransactionUseCase;
  final AddToInventoryUseCase _addToInventoryUseCase;
  final SkipProductUseCase _skipProductUseCase;
  int _messageCounter = 0;

  String _nextId() => 'msg-${++_messageCounter}';

  void _onStarted(
    BusinessAssistantStarted event,
    Emitter<BusinessAssistantState> emit,
  ) {
    emit(
      state.copyWith(
        messages: <ChatMessageEntity>[
          ChatMessageEntity(
            id: _nextId(),
            text:
                'Namaste! Main aapka Business Assistant hoon. Payments, reminders, ya reports — kuch bhi poochein.',
            isFromUser: false,
            createdAt: DateTime.now(),
          ),
        ],
      ),
    );
  }

  Future<void> _onMessageSent(
    BusinessAssistantMessageSent event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    final String trimmed = event.text.trim();
    if (trimmed.isEmpty) return;

    final userMsg = ChatMessageEntity(
      id: _nextId(),
      text: trimmed,
      isFromUser: true,
      createdAt: DateTime.now(),
    );

    emit(state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      customerCandidates: [],
      clearPending: true,
      clearVerifying: true,
      clearInventoryActions: true,
    ));

    final result = await _sendMessageUseCase(SendMessageParams.text(trimmed));
    _handleResult(result, emit);
  }

  /// Transcribes the recording into the input box instead of sending it, so
  /// the shopkeeper sees what was heard and can fix it before the AI reads it.
  Future<void> _onAudioRecorded(
    BusinessAssistantAudioRecorded event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    if (state.isTranscribing) return;
    emit(state.copyWith(isTranscribing: true));

    final result = await _transcribeAudioUseCase(event.audioPath);
    result.fold(
      (failure) {
        final notice = ChatMessageEntity(
          id: _nextId(),
          text: switch (failure) {
            NetworkFailure() || TimeoutFailure() =>
              'Internet nahi mil raha. Dobara boliye ya likh kar bhejiye.',
            _ => 'Awaaz saaf nahi aayi. Dobara boliye ya likh kar bhejiye.',
          },
          isFromUser: false,
          createdAt: DateTime.now(),
        );
        emit(state.copyWith(
          isTranscribing: false,
          messages: [...state.messages, notice],
        ));
      },
      (text) => emit(state.copyWith(
        isTranscribing: false,
        voiceDraft: text,
        voiceDraftVersion: state.voiceDraftVersion + 1,
      )),
    );
  }

  void _onCustomerPicked(
    BusinessAssistantCustomerPicked event,
    Emitter<BusinessAssistantState> emit,
  ) {
    // Store the picked candidate for verification — keep the original candidate
    // list so the user can go back to it if they reject the verification.
    emit(state.copyWith(verifyingCandidate: event.candidate));
  }

  Future<void> _onCustomerSelected(
    BusinessAssistantCustomerSelected event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    final pending = state.pendingTransaction;
    if (pending == null || state.isTyping) return;

    emit(state.copyWith(
      customerCandidates: [],
      clearPending: true,
      clearVerifying: true,
      isTyping: true,
    ));

    final result = await _confirmCustomerUseCase(
      ConfirmCustomerParams.existing(
        customerId: event.customerId,
        pendingTransaction: pending,
      ),
    );
    _handleResult(result, emit);
  }

  Future<void> _onPhoneSubmitted(
    BusinessAssistantPhoneSubmitted event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    final pending = state.pendingTransaction;
    if (pending == null || state.isTyping) return;

    emit(state.copyWith(
      customerCandidates: [],
      clearPending: true,
      clearVerifying: true,
      isTyping: true,
    ));

    final result = await _confirmCustomerUseCase(
      ConfirmCustomerParams.newCustomer(
        customerName: event.customerName,
        customerPhone: event.customerPhone,
        pendingTransaction: pending,
      ),
    );
    _handleResult(result, emit);
  }

  void _onOtherCustomerRequested(
    BusinessAssistantOtherCustomerRequested event,
    Emitter<BusinessAssistantState> emit,
  ) {
    emit(state.copyWith(customerCandidates: [], clearVerifying: true));
  }

  Future<void> _onDraftConfirmed(
    BusinessAssistantDraftConfirmed event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    // A confirm is already on its way: further taps must not record the sale again.
    if (state.isTyping) return;
    // Hide the draft card at once so it cannot be confirmed twice; a reply that
    // still needs the customer brings the pending transaction back.
    emit(state.copyWith(
      isTyping: true,
      customerCandidates: [],
      clearVerifying: true,
      clearPending: true,
    ));
    final result = await _confirmTransactionUseCase(
      ConfirmTransactionParams(
        pendingTransaction: event.pendingTransaction,
        customerId: event.customerId,
        customerName: event.customerName,
        customerPhone: event.customerPhone,
      ),
    );
    _handleResult(result, emit);
  }

  void _onDraftCancelled(
    BusinessAssistantDraftCancelled event,
    Emitter<BusinessAssistantState> emit,
  ) {
    emit(state.copyWith(clearPending: true, customerCandidates: [], clearVerifying: true));
  }

  void _onClarificationCancelled(
    BusinessAssistantClarificationCancelled event,
    Emitter<BusinessAssistantState> emit,
  ) {
    // Clear verifyingCandidate — returns user to the selection list.
    emit(state.copyWith(clearVerifying: true));
  }

  /// Handles the "Add to Inventory" form submission for a not-found product.
  Future<void> _onInventoryAdded(
    BusinessAssistantInventoryAdded event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    emit(state.copyWith(
      isTyping: true,
      clearInventoryActions: true,
    ));
    final result = await _addToInventoryUseCase(
      AddToInventoryParams(
        productName: event.productName,
        pricePerUnit: event.pricePerUnit,
        unit: event.unit,
        quantity: event.quantity,
        pendingTransaction: event.pendingTransaction,
      ),
    );
    _handleResult(result, emit);
  }

  /// Handles the "Skip & Continue" action for one or more not-found products.
  Future<void> _onProductSkipped(
    BusinessAssistantProductSkipped event,
    Emitter<BusinessAssistantState> emit,
  ) async {
    emit(state.copyWith(
      isTyping: true,
      clearInventoryActions: true,
    ));
    final result = await _skipProductUseCase(
      SkipProductParams(
        productNames: event.productNames,
        pendingTransaction: event.pendingTransaction,
      ),
    );
    _handleResult(result, emit);
  }

  void _handleResult(
    dynamic result,
    Emitter<BusinessAssistantState> emit,
  ) {
    result.fold(
      (failure) {
        final errorMsg = ChatMessageEntity(
          id: _nextId(),
          text: 'Sorry, something went wrong. Please try again.',
          isFromUser: false,
          createdAt: DateTime.now(),
        );
        emit(state.copyWith(
          messages: [...state.messages, errorMsg],
          isTyping: false,
          error: failure.message,
          customerCandidates: [],
          clearPending: true,
          clearVerifying: true,
        ));
      },
      (ChatResult data) {
        final replyMsg = ChatMessageEntity(
          id: _nextId(),
          text: data.reply,
          isFromUser: false,
          createdAt: DateTime.now(),
          audioUrl: data.audioUrl,
          transactions: data.transactions,
          confidence: data.confidence,
          clarificationNeeded: data.clarificationNeeded,
          murilAnalysis: data.murilAnalysis,
          transactionDraft: data.transactionDraft,
          inventoryActionNeeded: data.inventoryActionNeeded,
          productOptions: data.productOptions,
        );
        emit(state.copyWith(
          messages: [...state.messages, replyMsg],
          isTyping: false,
          customerCandidates: data.customerCandidates,
          pendingTransaction: data.pendingTransaction,
          clearPending: data.pendingTransaction == null,
          clearVerifying: true,
          detectedLanguage: data.murilAnalysis?.detectedLanguage,
          inventoryActionNeeded: data.inventoryActionNeeded,
          clearInventoryActions: data.inventoryActionNeeded.isEmpty,
        ));
      },
    );
  }
}
