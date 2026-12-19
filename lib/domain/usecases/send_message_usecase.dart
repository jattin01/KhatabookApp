import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

/// Use case for sending a text message to the AI assistant.
///
/// Voice goes through [TranscribeAudioUseCase] first; the reviewed text is
/// then sent here like any typed message.
class SendMessageUseCase {
  /// Creates the use case.
  SendMessageUseCase(this._chatRepository);

  final ChatRepository _chatRepository;

  /// Sends a text message and returns the full AI response.
  Future<Either<Failure, ChatResult>> call(
    SendMessageParams params,
  ) async {
    return _chatRepository.sendMessage(message: params.message);
  }
}

/// Parameters for [SendMessageUseCase].
class SendMessageParams extends Equatable {
  /// Creates text message parameters.
  const SendMessageParams.text(this.message);

  /// Text message content.
  final String message;

  @override
  List<Object?> get props => [message];
}
