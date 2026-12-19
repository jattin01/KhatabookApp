part of 'business_assistant_bloc.dart';

/// State for [BusinessAssistantBloc].
final class BusinessAssistantState extends Equatable {
  const BusinessAssistantState({
    required this.messages,
    this.isTyping = false,
    this.error,
    this.customerCandidates = const [],
    this.pendingTransaction,
    this.verifyingCandidate,
    this.detectedLanguage,
    this.inventoryActionNeeded = const [],
    this.isTranscribing = false,
    this.voiceDraft,
    this.voiceDraftVersion = 0,
  });

  /// All chat messages, oldest first.
  final List<ChatMessageEntity> messages;

  /// True while the assistant is generating a reply.
  final bool isTyping;

  /// Non-null when the last operation failed.
  final String? error;

  /// Candidate list from backend — shown in selection widget.
  final List<ChatCustomerCandidate> customerCandidates;

  /// Serialised pending transaction to echo back to confirm-customer API.
  final Map<String, dynamic>? pendingTransaction;

  /// Set when the user picks one candidate from the list — triggers verification card.
  /// Distinct from [customerCandidates] so we can go back to the list on rejection.
  final ChatCustomerCandidate? verifyingCandidate;

  /// BCP-47 language tag detected by MuRIL for the most recent exchange
  /// (e.g. "hi-Latn", "hi-Deva", "en"). Shown in the AppBar language chip.
  final String? detectedLanguage;

  /// Products not found in inventory that require user action (Bug 3).
  /// Non-empty while the inline "Add / Skip" widget is visible.
  final List<InventoryActionProduct> inventoryActionNeeded;

  /// True while a voice recording is being turned into text.
  final bool isTranscribing;

  /// Latest transcribed voice text, to be placed in the input box for review.
  final String? voiceDraft;

  /// Increments with every new [voiceDraft] so the screen fills the input box
  /// even when the same words are transcribed twice.
  final int voiceDraftVersion;

  BusinessAssistantState copyWith({
    List<ChatMessageEntity>? messages,
    bool? isTyping,
    String? error,
    List<ChatCustomerCandidate>? customerCandidates,
    Map<String, dynamic>? pendingTransaction,
    ChatCustomerCandidate? verifyingCandidate,
    String? detectedLanguage,
    List<InventoryActionProduct>? inventoryActionNeeded,
    bool? isTranscribing,
    String? voiceDraft,
    int? voiceDraftVersion,
    bool clearPending = false,
    bool clearVerifying = false,
    bool clearInventoryActions = false,
  }) {
    return BusinessAssistantState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      error: error,
      customerCandidates: customerCandidates ?? this.customerCandidates,
      pendingTransaction:
          clearPending ? null : (pendingTransaction ?? this.pendingTransaction),
      verifyingCandidate: clearVerifying
          ? null
          : (verifyingCandidate ?? this.verifyingCandidate),
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
      inventoryActionNeeded: clearInventoryActions
          ? const []
          : (inventoryActionNeeded ?? this.inventoryActionNeeded),
      isTranscribing: isTranscribing ?? this.isTranscribing,
      voiceDraft: voiceDraft ?? this.voiceDraft,
      voiceDraftVersion: voiceDraftVersion ?? this.voiceDraftVersion,
    );
  }

  @override
  List<Object?> get props => [
        messages,
        isTyping,
        error,
        customerCandidates,
        pendingTransaction,
        verifyingCandidate,
        detectedLanguage,
        inventoryActionNeeded,
        isTranscribing,
        voiceDraft,
        voiceDraftVersion,
      ];
}
