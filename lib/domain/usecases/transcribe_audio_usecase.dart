import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/domain/repositories/chat_repository.dart';
import 'package:dartz/dartz.dart';

/// Turns a recorded voice message into text.
///
/// The text goes into the chat input box for the user to check before
/// sending, so a misheard recording (e.g. background noise transcribed as
/// "Musik") never reaches the AI.
class TranscribeAudioUseCase {
  /// Creates the use case.
  TranscribeAudioUseCase(this._chatRepository);

  final ChatRepository _chatRepository;

  /// Returns the transcribed text, or a failure (no speech heard, offline…).
  Future<Either<Failure, String>> call(String audioPath) =>
      _chatRepository.transcribeAudio(audioPath: audioPath);
}
