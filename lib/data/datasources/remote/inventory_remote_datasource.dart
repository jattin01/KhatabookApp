import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:hisabwalla/data/models/inventory_model.dart';
import 'package:dio/dio.dart';

/// Remote datasource for inventory CRUD.
class InventoryRemoteDataSource {
  InventoryRemoteDataSource(this._dioClient);

  final DioClient _dioClient;

  Future<List<InventoryItemModel>> fetchInventory() async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        ApiEndpoints.inventory,
      );
      final data = response.data ?? <String, dynamic>{};
      final List<dynamic> items =
          data['items'] as List<dynamic>? ?? <dynamic>[];
      return items
          .whereType<Map<String, dynamic>>()
          .map(InventoryItemModel.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<InventoryItemModel> upsertItem(Map<String, dynamic> payload) async {
    try {
      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        ApiEndpoints.inventory,
        data: payload,
      );
      return InventoryItemModel.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> deleteItem(int id) async {
    try {
      await _dioClient.dio.delete<void>(ApiEndpoints.inventoryItem(id));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<List<InventoryItemModel>> searchProducts(String query) async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        ApiEndpoints.inventorySearch,
        queryParameters: <String, dynamic>{'q': query},
      );
      final data = response.data ?? <String, dynamic>{};
      final List<dynamic> items =
          data['items'] as List<dynamic>? ?? <dynamic>[];
      return items
          .whereType<Map<String, dynamic>>()
          .map(InventoryItemModel.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
