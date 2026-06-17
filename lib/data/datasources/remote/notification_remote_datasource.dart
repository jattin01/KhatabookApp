import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:hisabwalla/data/models/notification_model.dart';

class NotificationRemoteDataSource {
  const NotificationRemoteDataSource(this._dioClient);

  final DioClient _dioClient;

  Future<NotificationListModel> fetchNotifications() async {
    final response =
        await _dioClient.dio.get<Map<String, dynamic>>(ApiEndpoints.notifications);
    return NotificationListModel.fromJson(response.data!);
  }

  Future<void> markAllRead() async {
    await _dioClient.dio.patch<void>(ApiEndpoints.notificationsReadAll);
  }
}
