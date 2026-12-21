import 'dart:async';

import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:hisabwalla/domain/usecases/add_to_inventory_usecase.dart';
import 'package:hisabwalla/domain/usecases/confirm_customer_usecase.dart';
import 'package:hisabwalla/domain/usecases/confirm_transaction_usecase.dart';
import 'package:hisabwalla/domain/usecases/send_message_usecase.dart';
import 'package:hisabwalla/domain/usecases/skip_product_usecase.dart';
import 'package:hisabwalla/domain/usecases/transcribe_audio_usecase.dart';
import 'package:hisabwalla/presentation/blocs/home/business_assistant_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSendMessageUseCase extends Mock implements SendMessageUseCase {}

class _MockTranscribeAudioUseCase extends Mock
    implements TranscribeAudioUseCase {}

class _MockConfirmCustomerUseCase extends Mock
    implements ConfirmCustomerUseCase {}

class _MockConfirmTransactionUseCase extends Mock
    implements ConfirmTransactionUseCase {}

class _MockAddToInventoryUseCase extends Mock
    implements AddToInventoryUseCase {}

class _MockSkipProductUseCase extends Mock implements SkipProductUseCase {}

void main() {
  const audioPath = '/tmp/voice.m4a';

  late _MockSendMessageUseCase sendMessage;
  late _MockTranscribeAudioUseCase transcribe;

  setUpAll(() {
    registerFallbackValue(const SendMessageParams.text(''));
  });

  setUp(() {
    sendMessage = _MockSendMessageUseCase();
    transcribe = _MockTranscribeAudioUseCase();
  });

  BusinessAssistantBloc buildBloc() => BusinessAssistantBloc(
        sendMessageUseCase: sendMessage,
        transcribeAudioUseCase: transcribe,
        confirmCustomerUseCase: _MockConfirmCustomerUseCase(),
        confirmTransactionUseCase: _MockConfirmTransactionUseCase(),
        addToInventoryUseCase: _MockAddToInventoryUseCase(),
        skipProductUseCase: _MockSkipProductUseCase(),
      );

  group('BusinessAssistantBloc voice recording', () {
    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'puts the transcribed text in the input box without sending it',
      build: () {
        when(() => transcribe(audioPath))
            .thenAnswer((_) async => const Right('Ram ne 2 kg chawal liya'));
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const BusinessAssistantAudioRecorded(audioPath: audioPath)),
      expect: () => <Matcher>[
        isA<BusinessAssistantState>()
            .having((s) => s.isTranscribing, 'isTranscribing', true),
        isA<BusinessAssistantState>()
            .having((s) => s.isTranscribing, 'isTranscribing', false)
            .having((s) => s.voiceDraft, 'voiceDraft', 'Ram ne 2 kg chawal liya')
            .having((s) => s.voiceDraftVersion, 'voiceDraftVersion', 1)
            .having((s) => s.messages, 'messages', isEmpty),
      ],
      verify: (_) => verifyNever(() => sendMessage(any())),
    );

    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'same words twice still bump the version so the box is refilled',
      build: () {
        when(() => transcribe(audioPath))
            .thenAnswer((_) async => const Right('500 udhaar'));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const BusinessAssistantAudioRecorded(audioPath: audioPath));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BusinessAssistantAudioRecorded(audioPath: audioPath));
      },
      skip: 2,
      expect: () => <Matcher>[
        isA<BusinessAssistantState>()
            .having((s) => s.isTranscribing, 'isTranscribing', true),
        isA<BusinessAssistantState>()
            .having((s) => s.voiceDraftVersion, 'voiceDraftVersion', 2),
      ],
    );

    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'no speech heard: tells the user in Hinglish, sends nothing',
      build: () {
        when(() => transcribe(audioPath)).thenAnswer(
            (_) async => const Left(ServerFailure('Empty transcription returned')));
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const BusinessAssistantAudioRecorded(audioPath: audioPath)),
      expect: () => <Matcher>[
        isA<BusinessAssistantState>()
            .having((s) => s.isTranscribing, 'isTranscribing', true),
        isA<BusinessAssistantState>()
            .having((s) => s.isTranscribing, 'isTranscribing', false)
            .having((s) => s.voiceDraft, 'voiceDraft', isNull)
            .having(
              (s) => s.messages.single.text,
              'notice',
              startsWith('Awaaz saaf nahi aayi'),
            ),
      ],
      verify: (_) => verifyNever(() => sendMessage(any())),
    );

    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'offline: says the internet is the problem',
      build: () {
        when(() => transcribe(audioPath))
            .thenAnswer((_) async => const Left(NetworkFailure()));
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const BusinessAssistantAudioRecorded(audioPath: audioPath)),
      skip: 1,
      expect: () => <Matcher>[
        isA<BusinessAssistantState>().having(
          (s) => s.messages.single.text,
          'notice',
          startsWith('Internet nahi mil raha'),
        ),
      ],
    );

    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'a second recording while transcribing is ignored',
      build: () {
        when(() => transcribe(audioPath)).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const Right('ek');
        });
        return buildBloc();
      },
      act: (bloc) {
        bloc
          ..add(const BusinessAssistantAudioRecorded(audioPath: audioPath))
          ..add(const BusinessAssistantAudioRecorded(audioPath: audioPath));
      },
      wait: const Duration(milliseconds: 60),
      verify: (_) => verify(() => transcribe(audioPath)).called(1),
    );
  });

  group('BusinessAssistantBloc draft confirm', () {
    const tx = <String, dynamic>{'type': 'sale', 'customer_name': 'Aakash'};
    const ChatResult recorded = (
      reply: 'Sale recorded',
      audioUrl: null,
      transactions: [],
      confidence: null,
      clarificationNeeded: null,
      customerCandidates: [],
      pendingTransaction: null,
      murilAnalysis: null,
      transactionDraft: null,
      inventoryActionNeeded: [],
      productOptions: [],
    );

    late _MockConfirmTransactionUseCase confirmTx;

    setUpAll(() {
      registerFallbackValue(const ConfirmTransactionParams(pendingTransaction: tx));
    });

    blocTest<BusinessAssistantBloc, BusinessAssistantState>(
      'repeated Confirm taps while the first is in flight record the sale once',
      build: () {
        confirmTx = _MockConfirmTransactionUseCase();
        final reply = Completer<Either<Failure, ChatResult>>();
        when(() => confirmTx(any())).thenAnswer((_) => reply.future);
        Future<void>.delayed(const Duration(milliseconds: 20),
            () => reply.complete(const Right(recorded)));
        return BusinessAssistantBloc(
          sendMessageUseCase: sendMessage,
          transcribeAudioUseCase: transcribe,
          confirmCustomerUseCase: _MockConfirmCustomerUseCase(),
          confirmTransactionUseCase: confirmTx,
          addToInventoryUseCase: _MockAddToInventoryUseCase(),
          skipProductUseCase: _MockSkipProductUseCase(),
        );
      },
      act: (bloc) {
        for (var i = 0; i < 8; i++) {
          bloc.add(const BusinessAssistantDraftConfirmed(pendingTransaction: tx));
        }
      },
      wait: const Duration(milliseconds: 60),
      verify: (bloc) {
        verify(() => confirmTx(any())).called(1);
        expect(bloc.state.isTyping, isFalse);
      },
    );
  });
}
