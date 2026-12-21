import 'package:hisabwalla/app/themes/app_colors.dart';
import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/core/utils/extensions/date_extension.dart';
import 'package:hisabwalla/domain/entities/chat_customer_candidate.dart';
import 'package:hisabwalla/domain/entities/chat_message_entity.dart';
import 'package:hisabwalla/domain/entities/chat_transaction_entity.dart';
import 'package:hisabwalla/domain/entities/inventory_action_product.dart';
import 'package:hisabwalla/domain/entities/inventory_entity.dart';
import 'package:hisabwalla/injection/injection_container.dart';
import 'package:hisabwalla/presentation/blocs/home/business_assistant_bloc.dart';
import 'package:hisabwalla/presentation/blocs/inventory/inventory_bloc.dart';
import 'package:hisabwalla/presentation/screens/home/widgets/transaction_draft_card.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class BusinessAssistantScreen extends StatefulWidget {
  const BusinessAssistantScreen({super.key});

  @override
  State<BusinessAssistantScreen> createState() =>
      _BusinessAssistantScreenState();
}

class _BusinessAssistantScreenState extends State<BusinessAssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isRecording = false;
  bool _isEditingTransaction = false;
  String? _playingMessageId;
  int _shownVoiceDraftVersion = 0;

  @override
  void initState() {
    super.initState();
    context.read<BusinessAssistantBloc>().add(const BusinessAssistantStarted());
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed || state == PlayerState.stopped) {
        if (mounted) setState(() => _playingMessageId = null);
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocus.dispose();
    _scrollController.dispose();
    _recorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _sendTextMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    context
        .read<BusinessAssistantBloc>()
        .add(BusinessAssistantMessageSent(text: text));
    _scrollToBottom();
  }

  /// Puts the transcribed voice text in the input box, cursor at the end, so
  /// the user can check or correct it and tap Send.
  void _showVoiceDraft(String text) {
    _inputController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _inputFocus.requestFocus();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _recorder.stop();
      setState(() => _isRecording = false);
      if (path != null && mounted) {
        context
            .read<BusinessAssistantBloc>()
            .add(BusinessAssistantAudioRecorded(audioPath: path));
      }
    } else {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission is required')),
          );
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000),
        path: path,
      );
      setState(() => _isRecording = true);
    }
  }

  Future<void> _toggleAudioPlayback(ChatMessageEntity message) async {
    if (_playingMessageId == message.id) {
      await _audioPlayer.stop();
      setState(() => _playingMessageId = null);
      return;
    }
    setState(() => _playingMessageId = message.id);
    if (message.audioUrl != null) {
      await _audioPlayer.play(UrlSource(message.audioUrl!));
    } else if (message.audioPath != null) {
      await _audioPlayer.play(DeviceFileSource(message.audioPath!));
    }
  }

  bool _hasClarificationWidget(BusinessAssistantState state) {
    return state.inventoryActionNeeded.isNotEmpty ||
        state.verifyingCandidate != null ||
        state.customerCandidates.isNotEmpty ||
        state.pendingTransaction != null;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppDimensions.mediumDuration,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<InventoryBloc>(
      create: (_) => getIt<InventoryBloc>()..add(const InventoryStarted()),
      child: Builder(builder: (ctx) => _buildScaffold(ctx)),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.palette.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy_outlined,
                  color: context.palette.onPrimarySoft, size: 20),
            ),
            const SizedBox(width: AppDimensions.spaceMD),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Business Assistant', style: context.textStyles.title),
                Text(
                  'AI-powered help',
                  style: context.textStyles.label
                      .copyWith(color: context.palette.textSecondary),
                ),
              ],
            ),
          ],
        ),
        centerTitle: false,
        actions: <Widget>[
          BlocSelector<BusinessAssistantBloc, BusinessAssistantState, String?>(
            selector: (state) => state.detectedLanguage,
            builder: (context, lang) {
              if (lang == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: AppDimensions.spaceMD),
                child: _LanguageChip(language: lang),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<BusinessAssistantBloc, BusinessAssistantState>(
        listener: (context, state) {
          if (state.voiceDraftVersion != _shownVoiceDraftVersion) {
            _shownVoiceDraftVersion = state.voiceDraftVersion;
            _showVoiceDraft(state.voiceDraft ?? '');
          }
          _scrollToBottom();
        },
        builder: (context, state) {
          return Column(
            children: <Widget>[
              if (_isRecording) const _RecordingBanner(),
              if (state.isTranscribing) const _TranscribingBanner(),
              if (_isEditingTransaction) const _EditingTransactionBanner(),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(AppDimensions.pagePadding),
                  itemCount: state.messages.length +
                      (state.isTyping ? 1 : 0) +
                      (_hasClarificationWidget(state) ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (state.isTyping && index == state.messages.length) {
                      return const _TypingIndicator();
                    }

                    final clarificationIndex =
                        state.messages.length + (state.isTyping ? 1 : 0);
                    if (_hasClarificationWidget(state) &&
                        index == clarificationIndex) {
                      // Priority 0: inventory action required — show inline
                      // add/skip widget before any customer clarification.
                      if (state.inventoryActionNeeded.isNotEmpty) {
                        return _InventoryActionWidget(
                          // Fresh form state for each new set of products.
                          key: ValueKey<String>(state.inventoryActionNeeded
                              .map((p) => p.productNameRaw)
                              .join('|')),
                          products: state.inventoryActionNeeded,
                          pendingTransaction:
                              state.pendingTransaction ?? const {},
                        );
                      }

                      // Priority 1: user picked a candidate → show verification
                      if (state.verifyingCandidate != null) {
                        final candidate = state.verifyingCandidate!;
                        return _CustomerVerificationWidget(
                          candidate: candidate,
                          onConfirm: () => context
                              .read<BusinessAssistantBloc>()
                              .add(BusinessAssistantCustomerSelected(
                                  customerId: candidate.id)),
                          // Reject goes back to selection list
                          onReject: () => context
                              .read<BusinessAssistantBloc>()
                              .add(
                                  const BusinessAssistantClarificationCancelled()),
                        );
                      }

                      // Priority 2: backend returned candidates → always show list
                      // (even for single match — user must explicitly pick)
                      if (state.customerCandidates.isNotEmpty) {
                        return _CustomerSelectionWidget(
                          candidates: state.customerCandidates,
                          onSelected: (candidate) => context
                              .read<BusinessAssistantBloc>()
                              .add(BusinessAssistantCustomerPicked(
                                  candidate: candidate)),
                          onOtherCustomer: () => context
                              .read<BusinessAssistantBloc>()
                              .add(
                                  const BusinessAssistantOtherCustomerRequested()),
                        );
                      }

                      // Priority 3: no candidates → name+phone form
                      final prefillName =
                          state.pendingTransaction?['customer_name']
                                  as String? ??
                              '';
                      return _PhoneInputWidget(
                        prefillName: prefillName,
                        onSubmit: (name, phone) => context
                            .read<BusinessAssistantBloc>()
                            .add(BusinessAssistantPhoneSubmitted(
                              customerName: name,
                              customerPhone: phone,
                            )),
                      );
                    }

                    final msg = state.messages[index];
                    return _ChatBubble(
                      message: msg,
                      isPlaying: _playingMessageId == msg.id,
                      onPlayTap: (msg.isAudio || msg.audioUrl != null)
                          ? () => _toggleAudioPlayback(msg)
                          : null,
                      onEditingChanged: (editing) =>
                          setState(() => _isEditingTransaction = editing),
                    );
                  },
                ),
              ),
              _QuickReplyBar(
                onTap: (text) {
                  _inputController.clear();
                  context
                      .read<BusinessAssistantBloc>()
                      .add(BusinessAssistantMessageSent(text: text));
                  _scrollToBottom();
                },
              ),
              _InputBar(
                controller: _inputController,
                focusNode: _inputFocus,
                isRecording: _isRecording,
                isTranscribing: state.isTranscribing,
                onSend: _sendTextMessage,
                onMicTap: _toggleRecording,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Editing transaction banner ────────────────────────────────────────────────

class _EditingTransactionBanner extends StatelessWidget {
  const _EditingTransactionBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.palette.warningSoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceLG,
        vertical: AppDimensions.spaceSM,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.circle, size: 8, color: context.palette.onWarningSoft),
          const SizedBox(width: AppDimensions.spaceSM),
          Text(
            'Editing transaction',
            style: context.textStyles.label.copyWith(color: context.palette.onWarningSoft),
          ),
        ],
      ),
    );
  }
}

// ── Recording banner ──────────────────────────────────────────────────────────

class _RecordingBanner extends StatelessWidget {
  const _RecordingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.palette.errorSoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceLG,
        vertical: AppDimensions.spaceSM,
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.mic, color: AppColors.error, size: 16),
          const SizedBox(width: AppDimensions.spaceSM),
          Text(
            'Bol rahe hain… khatam karke mic dabayein',
            style: context.textStyles.label.copyWith(color: AppColors.error),
          ),
        ],
      ),
    );
  }
}

/// Shown while a voice recording is being turned into text.
class _TranscribingBanner extends StatelessWidget {
  const _TranscribingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.palette.primarySoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceLG,
        vertical: AppDimensions.spaceSM,
      ),
      child: Row(
        children: <Widget>[
          SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.palette.onPrimarySoft,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Text(
            'Sun raha hoon… text neeche box mein aayega',
            style: context.textStyles.label
                .copyWith(color: context.palette.onPrimarySoft),
          ),
        ],
      ),
    );
  }
}

// ── Chat bubble ───────────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isPlaying,
    this.onPlayTap,
    this.onEditingChanged,
  });

  final ChatMessageEntity message;
  final bool isPlaying;
  final VoidCallback? onPlayTap;
  final ValueChanged<bool>? onEditingChanged;

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.isFromUser;
    final bool hasDraft = !isUser && message.transactionDraft != null;
    final Color bubbleColor = isUser
        ? AppColors.primary
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final Color textColor =
        isUser ? Colors.white : Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Bubble row
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (!isUser) ...<Widget>[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: context.palette.primarySoft,
                  child: Icon(Icons.smart_toy_outlined,
                      size: 16, color: context.palette.onPrimarySoft),
                ),
                const SizedBox(width: AppDimensions.spaceSM),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.72,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceSM,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(AppDimensions.radiusLG),
                          topRight: const Radius.circular(AppDimensions.radiusLG),
                          bottomLeft: Radius.circular(
                            isUser ? AppDimensions.radiusLG : AppDimensions.radiusSM,
                          ),
                          bottomRight: Radius.circular(
                            isUser ? AppDimensions.radiusSM : AppDimensions.radiusLG,
                          ),
                        ),
                      ),
                      child: _BubbleContent(
                        message: message,
                        textColor: textColor,
                        isPlaying: isPlaying,
                        onPlayTap: onPlayTap,
                        onEditingChanged: onEditingChanged,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message.createdAt.displayTime,
                      style: context.textStyles.label.copyWith(
                        color: context.palette.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (isUser) const SizedBox(width: AppDimensions.spaceSM),
            ],
          ),

          // Tap-to-choose catalog products for a loosely matched item
          if (!isUser && message.productOptions.isNotEmpty)
            _ProductOptionsPicker(message: message),

          // Full-width draft card rendered below the bubble
          if (hasDraft)
            BlocBuilder<BusinessAssistantBloc, BusinessAssistantState>(
              buildWhen: (prev, curr) =>
                  prev.pendingTransaction != curr.pendingTransaction,
              builder: (ctx, state) {
                final pending = state.pendingTransaction;
                if (pending == null) return const SizedBox.shrink();
                final inventoryState = ctx.watch<InventoryBloc>().state;
                final List<InventoryItemEntity> inventoryItems =
                    switch (inventoryState) {
                  InventorySuccess(items: final items) => items,
                  InventoryActionInProgress(items: final items) => items,
                  _ => const <InventoryItemEntity>[],
                };
                return TransactionDraftCard(
                  draft: message.transactionDraft!,
                  pendingTransaction: pending,
                  inventoryItems: inventoryItems,
                  onEditingChanged: onEditingChanged,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _BubbleContent extends StatelessWidget {
  const _BubbleContent({
    required this.message,
    required this.textColor,
    required this.isPlaying,
    this.onPlayTap,
    this.onEditingChanged,
  });

  final ChatMessageEntity message;
  final Color textColor;
  final bool isPlaying;
  final VoidCallback? onPlayTap;
  final ValueChanged<bool>? onEditingChanged;

  @override
  Widget build(BuildContext context) {
    // User voice message
    if (message.isAudio) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GestureDetector(
            onTap: onPlayTap,
            child: Icon(
              isPlaying ? Icons.stop_circle_outlined : Icons.play_circle_outline,
              color: textColor,
              size: 28,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Text(
            isPlaying ? 'Playing…' : 'Voice message',
            style: context.textStyles.body.copyWith(color: textColor),
          ),
        ],
      );
    }

    final bool isAssistant = !message.isFromUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Date + time header for every assistant message
        if (isAssistant) ...<Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.access_time_rounded,
                  size: 11, color: textColor.withOpacity(0.5)),
              const SizedBox(width: 3),
              Text(
                message.createdAt.displayDateTime,
                style: context.textStyles.label.copyWith(
                  color: textColor.withOpacity(0.5),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceSM),
        ],

        // Reply text
        Text(
          message.text,
          style: context.textStyles.body.copyWith(color: textColor),
        ),

        // Transaction cards (recorded transactions)
        if (message.transactions.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppDimensions.spaceMD),
          ...message.transactions.map(
            (t) => _TransactionCard(transaction: t),
          ),
        ],

        // Clarification needed — only when it adds something: the backend
        // usually sends the question as the reply text too, and showing it
        // twice in one bubble reads as a glitch.
        if (isAssistant &&
            message.clarificationNeeded != null &&
            message.clarificationNeeded!.trim().isNotEmpty &&
            message.clarificationNeeded!.trim() != message.text.trim()) ...<Widget>[
          const SizedBox(height: AppDimensions.spaceSM),
          _ClarificationBanner(text: message.clarificationNeeded!),
        ],

        // Inventory action needed banner (Bug 3)
        if (isAssistant &&
            message.inventoryActionNeeded.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppDimensions.spaceSM),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceSM,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSM),
              border: Border.all(color: AppColors.warning.withOpacity(0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.inventory_2_outlined,
                    size: 12, color: context.palette.onWarningSoft),
                const SizedBox(width: 4),
                Text(
                  'Action needed — check below',
                  style: context.textStyles.label.copyWith(
                    color: context.palette.onWarningSoft,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],

        // TTS listen button
        if (message.audioUrl != null) ...<Widget>[
          const SizedBox(height: AppDimensions.spaceSM),
          GestureDetector(
            onTap: onPlayTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  isPlaying
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_outlined,
                  color: textColor,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  isPlaying ? 'Stop' : 'Listen',
                  style: context.textStyles.label.copyWith(color: textColor),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ── Transaction card ──────────────────────────────────────────────────────────

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.transaction});

  final ChatTransactionEntity transaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spaceSM),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceSM,
            ),
            decoration: BoxDecoration(
              color: context.palette.primarySoft,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppDimensions.radiusMD),
                topRight: Radius.circular(AppDimensions.radiusMD),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(_typeIcon(transaction.type),
                    size: 16, color: context.palette.onPrimarySoft),
                const SizedBox(width: AppDimensions.spaceXS),
                Text(
                  transaction.type.toUpperCase(),
                  style: context.textStyles.label.copyWith(
                    color: context.palette.onPrimarySoft,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                const Spacer(),
                _StatusChip(status: transaction.status),
              ],
            ),
          ),

          // Details grid
          Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            child: Column(
              children: <Widget>[
                if (transaction.customerName != null)
                  _DetailRow(
                    label: 'Customer',
                    value: transaction.customerName!,
                  ),
                if (transaction.totalAmount != null)
                  _DetailRow(
                    label: 'Total',
                    value: _fmt(transaction.totalAmount!),
                    valueColor: context.palette.textPrimary,
                    bold: true,
                  ),
                if (transaction.amountPaid != null)
                  _DetailRow(
                    label: 'Paid',
                    value: _fmt(transaction.amountPaid!),
                    valueColor: AppColors.success,
                  ),
                if (transaction.pendingAmount != null &&
                    transaction.pendingAmount! > 0)
                  _DetailRow(
                    label: 'Pending',
                    value: _fmt(transaction.pendingAmount!),
                    valueColor: AppColors.error,
                  ),
                if (transaction.customerTotalPending != null &&
                    transaction.customerTotalPending! > 0)
                  _DetailRow(
                    label: 'Total Pending',
                    value: _fmt(transaction.customerTotalPending!),
                    valueColor: AppColors.warning,
                  ),
                if (transaction.isCredit)
                  const _DetailRow(
                    label: 'Type',
                    value: 'Credit',
                    valueColor: AppColors.info,
                  ),
              ],
            ),
          ),

          // Items
          if (transaction.items.isNotEmpty) ...<Widget>[
            Divider(height: 1, color: context.palette.border),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'ITEMS',
                    style: context.textStyles.label.copyWith(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceXS),
                  ...transaction.items.map((item) => _ItemRow(item: item)),
                ],
              ),
            ),
          ],

          // Note
          if (transaction.note != null && transaction.note!.isNotEmpty) ...<Widget>[
            Divider(height: 1, color: context.palette.border),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.notes_outlined,
                      size: 14, color: context.palette.textSecondary),
                  const SizedBox(width: AppDimensions.spaceXS),
                  Expanded(
                    child: Text(
                      transaction.note!,
                      style: context.textStyles.label
                          .copyWith(color: context.palette.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _typeIcon(String type) {
    return switch (type.toLowerCase()) {
      'purchase' => Icons.shopping_cart_outlined,
      'sale' => Icons.sell_outlined,
      'payment' => Icons.payments_outlined,
      'expense' => Icons.money_off_outlined,
      _ => Icons.receipt_outlined,
    };
  }

  static String _fmt(double amount) {
    final int rounded = amount.round();
    return '₹${rounded == amount ? rounded.toString() : amount.toStringAsFixed(2)}';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status.toLowerCase()) {
      'recorded' || 'completed' => (
          context.palette.primarySoft,
          context.palette.onPrimarySoft,
          Icons.check_circle_outline,
        ),
      'pending' => (
          context.palette.warningSoft,
          AppColors.warning,
          Icons.pending_outlined,
        ),
      'failed' => (
          context.palette.errorSoft,
          AppColors.error,
          Icons.cancel_outlined,
        ),
      _ => (
          context.palette.surfaceAlt,
          context.palette.textSecondary,
          Icons.info_outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 3),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: context.textStyles.label.copyWith(color: fg, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: context.textStyles.label.copyWith(color: context.palette.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: context.textStyles.label.copyWith(
                color: valueColor ?? context.palette.textPrimary,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final ChatTransactionItemEntity item;

  @override
  Widget build(BuildContext context) {
    final String qty = item.quantity == item.quantity.roundToDouble()
        ? item.quantity.toInt().toString()
        : item.quantity.toString();
    final String unit = item.unit != null ? ' ${item.unit}' : '';
    final String rate = item.ratePerUnit == item.ratePerUnit.roundToDouble()
        ? item.ratePerUnit.toInt().toString()
        : item.ratePerUnit.toStringAsFixed(2);
    final String sub = item.subtotal == item.subtotal.roundToDouble()
        ? item.subtotal.toInt().toString()
        : item.subtotal.toStringAsFixed(2);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          Icon(Icons.circle, size: 5, color: context.palette.textSecondary),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              item.name,
              style: context.textStyles.label.copyWith(color: context.palette.textPrimary),
            ),
          ),
          Text(
            '$qty$unit × ₹$rate = ₹$sub',
            style: context.textStyles.label.copyWith(color: context.palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Clarification banner ──────────────────────────────────────────────────────

class _ClarificationBanner extends StatelessWidget {
  const _ClarificationBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spaceSM),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSM),
        border: Border.all(color: AppColors.warning.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded,
              size: 14, color: AppColors.warning),
          const SizedBox(width: AppDimensions.spaceXS),
          Expanded(
            child: Text(
              text,
              style: context.textStyles.label.copyWith(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Product options (tap to choose) ───────────────────────────────────────────

/// Catalog products offered for a loosely matched sale item ("masmati rice").
/// Tapping one sends its name, so the shopkeeper does not have to type it.
/// Shown only while this is the latest message and nothing is being sent.
class _ProductOptionsPicker extends StatelessWidget {
  const _ProductOptionsPicker({required this.message});

  final ChatMessageEntity message;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BusinessAssistantBloc, BusinessAssistantState>(
      buildWhen: (prev, curr) =>
          prev.messages.length != curr.messages.length ||
          prev.isTyping != curr.isTyping,
      builder: (context, state) {
        final isLatest = state.messages.isNotEmpty &&
            state.messages.last.id == message.id;
        if (!isLatest || state.isTyping) return const SizedBox.shrink();
        final groups = message.productOptions;
        return Padding(
          padding: const EdgeInsets.only(
            left: 40,
            top: AppDimensions.spaceSM,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final group in groups) ...<Widget>[
                if (groups.length > 1)
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: AppDimensions.spaceXS),
                    child: Text(
                      "'${group.itemName}' ke liye:",
                      style: context.textStyles.label.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ),
                Wrap(
                  spacing: AppDimensions.spaceSM,
                  runSpacing: AppDimensions.spaceSM,
                  children: <Widget>[
                    for (final option in group.options)
                      _ProductOptionChip(label: option),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceSM),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ProductOptionChip extends StatelessWidget {
  const _ProductOptionChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.check_circle_outline,
          size: 16, color: AppColors.primary),
      label: Text(label, style: context.textStyles.label),
      backgroundColor: context.palette.primarySoft,
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
      shape: const StadiumBorder(),
      onPressed: () => context
          .read<BusinessAssistantBloc>()
          .add(BusinessAssistantMessageSent(text: label)),
    );
  }
}

// ── Typing indicator ──────────────────────────────────────────────────────────

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          CircleAvatar(
            radius: 16,
            backgroundColor: context.palette.primarySoft,
            child: Icon(Icons.smart_toy_outlined,
                size: 16, color: context.palette.onPrimarySoft),
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppDimensions.radiusLG),
                topRight: Radius.circular(AppDimensions.radiusLG),
                bottomLeft: Radius.circular(AppDimensions.radiusSM),
                bottomRight: Radius.circular(AppDimensions.radiusLG),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _Dot(),
                SizedBox(width: 4),
                _Dot(),
                SizedBox(width: 4),
                _Dot(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: context.palette.textSecondary,
        shape: BoxShape.circle,
      ),
    );
  }
}

// ── Customer selection ────────────────────────────────────────────────────────

class _CustomerSelectionWidget extends StatelessWidget {
  const _CustomerSelectionWidget({
    required this.candidates,
    required this.onSelected,
    required this.onOtherCustomer,
  });

  final List<ChatCustomerCandidate> candidates;
  final void Function(ChatCustomerCandidate candidate) onSelected;
  final VoidCallback onOtherCustomer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 48,
        right: AppDimensions.pagePadding,
        bottom: AppDimensions.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimensions.spaceSM),
            child: Row(
              children: <Widget>[
                const Icon(Icons.touch_app_outlined,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: AppDimensions.spaceXS),
                Text(
                  'Sahi customer select karo:',
                  style: context.textStyles.label.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ...candidates.map(
            (c) => _CandidateButton(
              candidate: c,
              onTap: () => onSelected(c),
            ),
          ),
          // Other customer option
          GestureDetector(
            onTap: onOtherCustomer,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceMD,
              ),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
                border: Border.all(
                  color: context.palette.textSecondary.withOpacity(0.4),
                  style: BorderStyle.solid,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.person_add_outlined,
                      size: 16, color: context.palette.textSecondary),
                  const SizedBox(width: AppDimensions.spaceXS),
                  Text(
                    'Doosra customer (list mein nahi hai)',
                    style: context.textStyles.label
                        .copyWith(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidateButton extends StatelessWidget {
  const _CandidateButton({required this.candidate, required this.onTap});

  final ChatCustomerCandidate candidate;
  final VoidCallback onTap;

  static String _fmtPhone(String? phone) {
    if (phone == null || phone.isEmpty) return 'Phone nahi hai';
    return phone;
  }

  static String _fmtPending(double pending) {
    final int rounded = pending.round();
    return '₹${rounded == pending ? rounded.toString() : pending.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: AppDimensions.spaceSM),
        padding: const EdgeInsets.all(AppDimensions.spaceMD),
        decoration: BoxDecoration(
          color: context.palette.primarySoft,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          border: Border.all(color: AppColors.primary.withOpacity(0.35)),
        ),
        child: Row(
          children: <Widget>[
            const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    candidate.name,
                    style:
                        context.textStyles.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      Icon(Icons.phone_outlined,
                          size: 13, color: context.palette.textSecondary),
                      const SizedBox(width: 3),
                      Text(
                        _fmtPhone(candidate.phone),
                        style: context.textStyles.label
                            .copyWith(color: context.palette.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 13, color: context.palette.textSecondary),
                      const SizedBox(width: 3),
                      Text(
                        'Baaki: ${_fmtPending(candidate.pending)}',
                        style: context.textStyles.label
                            .copyWith(color: context.palette.textSecondary),
                      ),
                    ],
                  ),
                  if (candidate.similarityScore != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Row(
                      children: <Widget>[
                        Icon(Icons.auto_awesome_outlined,
                            size: 13, color: context.palette.onPrimarySoft),
                        const SizedBox(width: 3),
                        Text(
                          'MuRIL match: ${(candidate.similarityScore! * 100).round()}%',
                          style: context.textStyles.label
                              .copyWith(color: context.palette.onPrimarySoft),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.palette.onPrimarySoft),
          ],
        ),
      ),
    );
  }
}

// ── Single-customer verification ──────────────────────────────────────────────

class _CustomerVerificationWidget extends StatelessWidget {
  const _CustomerVerificationWidget({
    required this.candidate,
    required this.onConfirm,
    required this.onReject,
  });

  final ChatCustomerCandidate candidate;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  static String _fmtPhone(String? phone) =>
      (phone == null || phone.isEmpty) ? 'Phone nahi hai' : phone;

  static String _fmtPending(double pending) {
    final int rounded = pending.round();
    return '₹${rounded == pending ? rounded.toString() : pending.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final String phone = _fmtPhone(candidate.phone);
    final bool hasPhone = candidate.phone != null && candidate.phone!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(
        left: 48,
        right: AppDimensions.pagePadding,
        bottom: AppDimensions.spaceMD,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceSM,
              ),
              decoration: BoxDecoration(
                color: context.palette.primarySoft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppDimensions.radiusMD),
                  topRight: Radius.circular(AppDimensions.radiusMD),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.verified_user_outlined,
                      size: 14, color: context.palette.onPrimarySoft),
                  const SizedBox(width: AppDimensions.spaceXS),
                  Text(
                    'Confirm karo — sahi customer hai?',
                    style: context.textStyles.label.copyWith(
                      color: context.palette.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // Customer details
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: context.palette.primarySoft,
                    child: Icon(Icons.person,
                        size: 22, color: context.palette.onPrimarySoft),
                  ),
                  const SizedBox(width: AppDimensions.spaceMD),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          candidate.name,
                          style: context.textStyles.body.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: <Widget>[
                            Icon(
                              hasPhone
                                  ? Icons.phone_outlined
                                  : Icons.phone_disabled_outlined,
                              size: 14,
                              color: hasPhone
                                  ? context.palette.textSecondary
                                  : AppColors.error,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              phone,
                              style: context.textStyles.label.copyWith(
                                color: hasPhone
                                    ? context.palette.textPrimary
                                    : AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: <Widget>[
                            Icon(Icons.account_balance_wallet_outlined,
                                size: 14, color: context.palette.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              'Baaki: ${_fmtPending(candidate.pending)}',
                              style: context.textStyles.label
                                  .copyWith(color: context.palette.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Instruction text
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
              ),
              child: Text(
                hasPhone
                    ? 'Upar diya naam aur mobile number verify karke confirm karo.'
                    : 'Is customer ka phone number registered nahi hai.',
                style: context.textStyles.label
                    .copyWith(color: context.palette.textSecondary),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceMD),

            Divider(height: 1, color: context.palette.border),

            // Action buttons
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceSM),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onReject,
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Galat customer'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusMD),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onConfirm,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Haan, sahi hai'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusMD),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── New-customer name + phone form ────────────────────────────────────────────

class _PhoneInputWidget extends StatefulWidget {
  const _PhoneInputWidget({
    required this.prefillName,
    required this.onSubmit,
  });

  /// Pre-filled from the AI-parsed customer name (may be empty for "Other Customer").
  final String prefillName;

  /// Called with (name, phone) — both guaranteed non-empty.
  final void Function(String name, String phone) onSubmit;

  @override
  State<_PhoneInputWidget> createState() => _PhoneInputWidgetState();
}

class _PhoneInputWidgetState extends State<_PhoneInputWidget> {
  late final TextEditingController _nameController;
  final TextEditingController _phoneController = TextEditingController();
  String? _nameError;
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.prefillName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Naam zaroori hai' : null;
      _phoneError = _validatePhone(phone);
    });
    if (_nameError != null || _phoneError != null) return;
    widget.onSubmit(name, phone);
  }

  /// Indian mobile: exactly 10 digits, starting with 6–9.
  static String? _validatePhone(String phone) {
    if (phone.isEmpty) return 'Mobile number zaroori hai';
    if (phone.length != 10) return '10 digit ka mobile number daaliye';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      return 'Valid mobile number daaliye';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 48,
        right: AppDimensions.pagePadding,
        bottom: AppDimensions.spaceMD,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          border: Border.all(color: AppColors.primary.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceSM,
              ),
              decoration: BoxDecoration(
                color: context.palette.primarySoft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppDimensions.radiusMD),
                  topRight: Radius.circular(AppDimensions.radiusMD),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.person_add_outlined,
                      size: 14, color: context.palette.onPrimarySoft),
                  const SizedBox(width: AppDimensions.spaceXS),
                  Text(
                    'Customer ki details bhariye',
                    style: context.textStyles.label.copyWith(
                      color: context.palette.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Name field
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Customer ka naam *',
                      hintText: 'Naam likhiye',
                      errorText: _nameError,
                      prefixIcon: const Icon(Icons.person_outline, size: 18),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMD),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceSM,
                      ),
                      isDense: true,
                    ),
                    onChanged: (_) {
                      if (_nameError != null) {
                        setState(() => _nameError = null);
                      }
                    },
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),

                  // Phone field
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: <TextInputFormatter>[
                      _IndianMobileFormatter(),
                    ],
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Mobile number *',
                      hintText: '10-digit number',
                      errorText: _phoneError,
                      // Country code is fixed to India (+91) and cannot be
                      // changed — always visible, not part of the input.
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(
                          left: AppDimensions.spaceSM,
                          right: AppDimensions.spaceXS,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(Icons.phone_outlined, size: 18),
                            const SizedBox(width: AppDimensions.spaceXS),
                            Text(
                              '+91',
                              style: context.textStyles.body.copyWith(
                                color: context.palette.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMD),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceSM,
                      ),
                      isDense: true,
                      // Live digit count so the user sees 10 are required.
                      counterText: '${_phoneController.text.length}/10',
                    ),
                    // Rebuild on every keystroke: updates the counter and
                    // enables Confirm only at exactly 10 digits.
                    onChanged: (_) => setState(() => _phoneError = null),
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _phoneController.text.length == 10 ? _submit : null,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Confirm karein'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusMD),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDimensions.spaceSM,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps only digits, max 10. A pasted "+91 98765 43210" or "098765..."
/// is reduced to the 10-digit local number.
class _IndianMobileFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length > 10 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

// ── MuRIL: Language chip (AppBar) ─────────────────────────────────────────────

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({required this.language});

  final String language;

  static String _label(String lang) => switch (lang) {
        'hi-Deva' => 'हिंदी',
        'hi-Latn' => 'Hinglish',
        'en' => 'English',
        _ => lang,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.palette.primarySoft,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.language_outlined,
              size: 12, color: context.palette.onPrimarySoft),
          const SizedBox(width: 3),
          Text(
            _label(language),
            style: context.textStyles.label
                .copyWith(color: context.palette.onPrimarySoft, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ── Quick reply chips ─────────────────────────────────────────────────────────

class _QuickReplyBar extends StatelessWidget {
  const _QuickReplyBar({required this.onTap});

  final void Function(String text) onTap;

  static const List<(String label, String message)> _chips = [
    ('Sale entry', 'Sale entry'),
    ('Payment received', 'Payment received'),
    ('Expense add', 'Expense add'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.pagePadding,
        ),
        itemCount: _chips.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: AppDimensions.spaceSM),
        itemBuilder: (context, index) {
          final (label, message) = _chips[index];
          return ActionChip(
            label: Text(label, style: context.textStyles.label),
            backgroundColor: context.palette.primarySoft,
            side: BorderSide(color: AppColors.primary.withOpacity(0.4)),
            shape: const StadiumBorder(),
            onPressed: () => onTap(message),
          );
        },
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.isRecording,
    required this.isTranscribing,
    required this.onSend,
    required this.onMicTap,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isRecording;
  final bool isTranscribing;
  final VoidCallback onSend;
  final VoidCallback onMicTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.pagePadding,
          AppDimensions.spaceSM,
          AppDimensions.pagePadding,
          AppDimensions.spaceMD,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                // Keep the keyboard's Send key sending, even though long voice
                // text wraps over several lines.
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText:
                      isTranscribing ? 'Sun raha hoon…' : 'Kuch bhi poochein…',
                  hintStyle: context.textStyles.body
                      .copyWith(color: context.palette.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusXL),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spaceLG,
                    vertical: AppDimensions.spaceMD,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            FloatingActionButton.small(
              heroTag: 'mic_fab',
              // Disabled while the previous recording is still being transcribed.
              onPressed: isTranscribing ? null : onMicTap,
              backgroundColor:
                  isRecording ? AppColors.error : context.palette.primarySoft,
              foregroundColor:
                  isRecording ? Colors.white : context.palette.onPrimarySoft,
              child: Icon(isRecording ? Icons.stop : Icons.mic),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            FloatingActionButton.small(
              heroTag: 'send_fab',
              onPressed: onSend,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Inventory action widget (Bug 3) ───────────────────────────────────────────

/// Shown below a chat bubble when the backend reports products that were not
/// found in inventory.  The user can either add each product to inventory
/// (inline form) or skip it so the transaction can continue.
class _InventoryActionWidget extends StatefulWidget {
  const _InventoryActionWidget({
    super.key,
    required this.products,
    required this.pendingTransaction,
  });

  final List<InventoryActionProduct> products;
  final Map<String, dynamic> pendingTransaction;

  @override
  State<_InventoryActionWidget> createState() => _InventoryActionWidgetState();
}

class _InventoryActionWidgetState extends State<_InventoryActionWidget> {
  /// Index of the product whose "Add" form is currently expanded; null = none.
  int? _expandedIndex;

  /// One price controller per product index (created lazily).
  final Map<int, TextEditingController> _priceControllers = {};

  /// Per-product selected unit (pre-filled from the server prefill hint).
  final Map<int, String?> _selectedUnits = {};

  /// Per-product editable name (AI may mis-transcribe the name).
  final Map<int, TextEditingController> _nameControllers = {};
  final Map<int, FocusNode> _nameFocusNodes = {};

  /// Inventory product the user picked from the suggestions, per index.
  final Map<int, InventoryItemEntity> _pickedItems = {};

  /// Per-product validation errors.
  final Map<int, String?> _unitErrors = {};
  final Map<int, String?> _priceErrors = {};
  final Map<int, String?> _nameErrors = {};

  static const List<String> _units = [
    'kg',
    'litre',
    'piece',
    'dozen',
    'packet',
    'box',
    'meter',
    'g',
  ];

  @override
  void dispose() {
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    for (final c in _nameControllers.values) {
      c.dispose();
    }
    for (final f in _nameFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(int index) {
    return _priceControllers.putIfAbsent(index, () => TextEditingController());
  }

  TextEditingController _nameController(int index) {
    return _nameControllers.putIfAbsent(index, () {
      final product = widget.products[index];
      return TextEditingController(
        text: product.addButton?.prefill?['product_name'] ??
            product.productName,
      );
    });
  }

  FocusNode _nameFocus(int index) =>
      _nameFocusNodes.putIfAbsent(index, () => FocusNode());

  List<InventoryItemEntity> _inventoryItems() {
    final state = context.read<InventoryBloc>().state;
    return switch (state) {
      InventorySuccess(items: final items) => items,
      InventoryActionInProgress(items: final items) => items,
      _ => const <InventoryItemEntity>[],
    };
  }

  /// Inventory products whose name contains the typed text (case-insensitive).
  Iterable<InventoryItemEntity> _suggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const <InventoryItemEntity>[];
    final matches = _inventoryItems()
        .where((i) => i.productName.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        // Names that start with the query come first.
        final aStarts = a.productName.toLowerCase().startsWith(q) ? 0 : 1;
        final bStarts = b.productName.toLowerCase().startsWith(q) ? 0 : 1;
        return aStarts.compareTo(bStarts);
      });
    return matches.take(8);
  }

  /// Fills price and unit from the inventory product the user picked.
  void _onItemPicked(int index, InventoryItemEntity item) {
    setState(() {
      _pickedItems[index] = item;
      _nameErrors[index] = null;
      final price = item.lastSalePrice;
      if (price != null && price > 0) {
        _controller(index).text = _formatPrice(price);
        _priceErrors[index] = null;
      }
      if (item.unit.isNotEmpty) {
        final lower = item.unit.toLowerCase();
        _selectedUnits[index] = _units.contains(lower) ? lower : item.unit;
        _unitErrors[index] = null;
      }
    });
  }

  static String _formatPrice(double price) =>
      price == price.roundToDouble()
          ? price.toStringAsFixed(0)
          : price.toString();

  /// Unit options, plus the picked product's unit if it isn't a standard one.
  List<String> _unitOptions(int index) {
    final unit = _selectedUnit(index);
    if (unit != null && unit.isNotEmpty && !_units.contains(unit)) {
      return <String>[..._units, unit];
    }
    return _units;
  }

  /// Returns the prefill unit for [product] if it's a valid entry in [_units].
  String? _prefillUnit(InventoryActionProduct product) {
    final hint = product.addButton?.prefill?['unit'];
    if (hint != null && _units.contains(hint)) return hint;
    return null;
  }

  String? _selectedUnit(int index) {
    if (_selectedUnits.containsKey(index)) return _selectedUnits[index];
    // Initialise from server prefill on first access
    final unit = _prefillUnit(widget.products[index]);
    _selectedUnits[index] = unit;
    return unit;
  }

  void _submitAdd(int index) {
    final product = widget.products[index];
    final name = _nameController(index).text.trim();
    final priceText = _controller(index).text.trim();
    final price = double.tryParse(priceText);
    final unit = _selectedUnit(index);
    setState(() {
      _nameErrors[index] = name.isEmpty ? 'Product naam zaroori hai' : null;
      _priceErrors[index] =
          price == null || price <= 0 ? 'Valid price zaroori hai' : null;
      _unitErrors[index] =
          (unit == null || unit.isEmpty) ? 'Unit select karo' : null;
    });
    if ((_nameErrors[index] ?? _priceErrors[index] ?? _unitErrors[index]) !=
        null) {
      return;
    }

    // Picked from the list, or typed a name that exactly matches an existing
    // inventory product → it is that product; keep its current stock.
    InventoryItemEntity? existing = _pickedItems[index];
    if (existing == null ||
        existing.productName.toLowerCase() != name.toLowerCase()) {
      existing = null;
      for (final item in _inventoryItems()) {
        if (item.productName.trim().toLowerCase() == name.toLowerCase()) {
          existing = item;
          break;
        }
      }
    }
    final productName = existing?.productName ?? name;

    context.read<BusinessAssistantBloc>().add(
          BusinessAssistantInventoryAdded(
            productName: productName,
            pricePerUnit: price!,
            unit: unit!,
            // Adding from chat must never reset an existing product's stock.
            quantity: existing?.quantity ?? 0.0,
            pendingTransaction: _renameItem(
              widget.pendingTransaction,
              product.productNameRaw,
              productName,
            ),
          ),
        );
    // The product list changed — refresh suggestions for later prompts.
    context.read<InventoryBloc>().add(const InventoryRefreshed());
  }

  /// Renames the order item [from] → [to] so the resumed order finds the
  /// product the user chose instead of the mis-transcribed name.
  static Map<String, dynamic> _renameItem(
    Map<String, dynamic> tx,
    String from,
    String to,
  ) {
    final items = tx['items'];
    if (from.isEmpty || items is! List) return tx;
    final fromLower = from.trim().toLowerCase();
    return <String, dynamic>{
      ...tx,
      'items': items.map((dynamic item) {
        if (item is Map &&
            (item['name'] ?? '').toString().trim().toLowerCase() ==
                fromLower) {
          return <String, dynamic>{...item.cast<String, dynamic>(), 'name': to};
        }
        return item;
      }).toList(),
    };
  }

  void _skipProduct(int index) {
    final product = widget.products[index];
    // Use productNameRaw so it matches the item name in pending_transaction.items
    context.read<BusinessAssistantBloc>().add(
          BusinessAssistantProductSkipped(
            productNames: [product.productNameRaw],
            pendingTransaction: widget.pendingTransaction,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 48,
        right: AppDimensions.pagePadding,
        bottom: AppDimensions.spaceMD,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          border: Border.all(color: AppColors.warning.withOpacity(0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMD,
                vertical: AppDimensions.spaceSM,
              ),
              decoration: BoxDecoration(
                color: context.palette.warningSoft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppDimensions.radiusMD),
                  topRight: Radius.circular(AppDimensions.radiusMD),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.inventory_2_outlined,
                      size: 14, color: context.palette.onWarningSoft),
                  const SizedBox(width: AppDimensions.spaceXS),
                  Text(
                    widget.products.length == 1
                        ? (widget.products.first.message.isNotEmpty
                            ? widget.products.first.message
                            : 'Product inventory mein nahi mila')
                        : 'Kuch products inventory mein nahi mile',
                    style: context.textStyles.label.copyWith(
                      color: context.palette.onWarningSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // Per-product rows
            ...widget.products.asMap().entries.map((entry) {
              final index = entry.key;
              final product = entry.value;
              final isExpanded = _expandedIndex == index;

              return Column(
                children: <Widget>[
                  if (index > 0)
                    Divider(height: 1, color: context.palette.border),
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.spaceMD),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // Product name row — show raw user word + normalised name if different
                        Row(
                          children: <Widget>[
                            const Icon(Icons.remove_circle_outline,
                                size: 14, color: AppColors.error),
                            const SizedBox(width: AppDimensions.spaceXS),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    product.productNameRaw.isNotEmpty
                                        ? product.productNameRaw
                                        : product.productName,
                                    style: context.textStyles.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: context.palette.textPrimary,
                                    ),
                                  ),
                                  if (product.productNameRaw.toLowerCase() !=
                                      product.productName.toLowerCase())
                                    Text(
                                      'Searching as: ${product.productName}',
                                      style: context.textStyles.label.copyWith(
                                        color: context.palette.textSecondary,
                                      ),
                                    ),
                                  if (widget.products.length > 1 &&
                                      product.message.isNotEmpty)
                                    Text(
                                      product.message,
                                      style: context.textStyles.label.copyWith(
                                        color: context.palette.onWarningSoft,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spaceSM),

                        // Action buttons row
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _skipProduct(index),
                                icon: const Icon(Icons.skip_next, size: 14),
                                label: const Text('Skip karo'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: context.palette.textSecondary,
                                  side: BorderSide(
                                      color: context.palette.border),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppDimensions.radiusMD),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spaceSM),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => setState(() {
                                  _expandedIndex =
                                      isExpanded ? null : index;
                                  _priceErrors[index] = null;
                                  _unitErrors[index] = null;
                                  _nameErrors[index] = null;
                                  // Re-initialise unit from the picked
                                  // product, else from the server prefill
                                  final picked = _pickedItems[index];
                                  _selectedUnits[index] = picked != null
                                      ? (_units.contains(
                                              picked.unit.toLowerCase())
                                          ? picked.unit.toLowerCase()
                                          : picked.unit)
                                      : _prefillUnit(product);
                                }),
                                icon: Icon(
                                  isExpanded
                                      ? Icons.expand_less
                                      : Icons.add_circle_outline,
                                  size: 14,
                                ),
                                label: Text(
                                    isExpanded ? 'Band karo' : 'Add karein'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppDimensions.radiusMD),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Inline add form — only visible for the expanded product
                        if (isExpanded) ...<Widget>[
                          const SizedBox(height: AppDimensions.spaceMD),

                          // Editable product name with inventory suggestions
                          _ProductNameField(
                            controller: _nameController(index),
                            focusNode: _nameFocus(index),
                            errorText: _nameErrors[index],
                            suggestions: _suggestions,
                            onSelected: (item) => _onItemPicked(index, item),
                            onChanged: (text) {
                              final picked = _pickedItems[index];
                              final stale = picked != null &&
                                  picked.productName.toLowerCase() !=
                                      text.trim().toLowerCase();
                              if (stale || _nameErrors[index] != null) {
                                setState(() {
                                  if (stale) _pickedItems.remove(index);
                                  _nameErrors[index] = null;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: AppDimensions.spaceSM),

                          // Price input field
                          TextField(
                            controller: _controller(index),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Sale price (per unit) *',
                              hintText: 'e.g. 750',
                              errorText: _priceErrors[index],
                              prefixIcon: const Icon(Icons.currency_rupee,
                                  size: 16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusMD),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spaceMD,
                                vertical: AppDimensions.spaceSM,
                              ),
                              isDense: true,
                            ),
                            onChanged: (_) {
                              if (_priceErrors[index] != null) {
                                setState(() => _priceErrors[index] = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppDimensions.spaceSM),

                          // Unit dropdown — pre-filled from server prefill hint
                          DropdownButtonFormField<String>(
                            value: _selectedUnit(index),
                            decoration: InputDecoration(
                              labelText: 'Unit *',
                              errorText: _unitErrors[index],
                              prefixIcon: const Icon(
                                  Icons.straighten_outlined,
                                  size: 16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusMD),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spaceMD,
                                vertical: AppDimensions.spaceSM,
                              ),
                              isDense: true,
                            ),
                            items: _unitOptions(index)
                                .map((u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(u),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() {
                              _selectedUnits[index] = v;
                              _unitErrors[index] = null;
                            }),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),

                          // Save & Continue button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _submitAdd(index),
                              icon: const Icon(Icons.save_outlined, size: 16),
                              label: const Text('Save & Continue'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppDimensions.radiusMD),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Product name input that suggests matching inventory products as the user
/// types. Picking one fills its price and unit; any other text is used as a
/// new product name.
class _ProductNameField extends StatelessWidget {
  const _ProductNameField({
    required this.controller,
    required this.focusNode,
    required this.errorText,
    required this.suggestions,
    required this.onSelected,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String? errorText;
  final Iterable<InventoryItemEntity> Function(String query) suggestions;
  final ValueChanged<InventoryItemEntity> onSelected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<InventoryItemEntity>(
      textEditingController: controller,
      focusNode: focusNode,
      displayStringForOption: (item) => item.productName,
      optionsBuilder: (value) => suggestions(value.text),
      onSelected: onSelected,
      fieldViewBuilder: (context, textController, node, onFieldSubmitted) {
        return TextField(
          controller: textController,
          focusNode: node,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: onChanged,
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: 'Product naam *',
            hintText: 'Naam likhiye ya list se chuniye',
            errorText: errorText,
            prefixIcon: const Icon(Icons.inventory_2_outlined, size: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceSM,
            ),
            isDense: true,
          ),
        );
      },
      optionsViewBuilder: (context, onOptionSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: context.palette.border),
                itemBuilder: (context, i) {
                  final item = options.elementAt(i);
                  final price = item.lastSalePrice;
                  return ListTile(
                    dense: true,
                    title: Text(
                      item.productName,
                      style: context.textStyles.body.copyWith(
                        color: context.palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      price != null && price > 0
                          ? 'Rs.${price.toStringAsFixed(0)}/${item.unit}'
                          : item.unit,
                      style: context.textStyles.label.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                    onTap: () => onOptionSelected(item),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
