import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/errors/app_exception.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:dio/dio.dart';

/// Calls the backend ElevenLabs Speech-to-Text endpoint to transcribe audio.
class TranscriptionRemoteDataSource {
  TranscriptionRemoteDataSource(this._dioClient);

  final DioClient _dioClient;

  /// Transcribes the audio file at [audioPath] and returns the raw text.
  Future<String> transcribeAudio(String audioPath) async {
    try {
      final formData = FormData.fromMap(<String, dynamic>{
        'audio': await MultipartFile.fromFile(
          audioPath,
          filename: audioPath.split('/').last,
        ),
      });

      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        ApiEndpoints.chatTranscribe,
        data: formData,
      );

      final text = response.data?['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw const ServerException('Empty transcription returned');
      }
      return text.trim();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
