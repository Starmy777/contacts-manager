import 'package:dio/dio.dart';

import 'package:contacts_manager/core/network/api_client.dart';
import '../../models/contact_model.dart';

class ContactApiException implements Exception {
  final DioExceptionType type;
  final int? status;
  ContactApiException(DioException error)
    : type = error.type,
      status = error.response?.statusCode;
  @override
  String toString() => 'Contact request failed: ${status ?? type.name}';
}

class ContactRemoteDataSource {
  final ApiClient apiClient;

  ContactRemoteDataSource(this.apiClient);

  Future<List<ContactModel>> getContacts({int limit = 20, int skip = 0}) async {
    try {
      final response = await apiClient.dio.get(
        '/users',
        queryParameters: {'limit': limit, 'skip': skip},
      );

      final List users = response.data['users'];

      return users.map((user) => ContactModel.fromJson(user)).toList();
    } on DioException catch (e) {
      throw ContactApiException(e);
    }
  }

  Future<List<ContactModel>> searchContacts(String query) async {
    try {
      final response = await apiClient.dio.get(
        '/users/search',
        queryParameters: {'q': query},
      );

      final List users = response.data['users'];

      return users.map((user) => ContactModel.fromJson(user)).toList();
    } on DioException catch (e) {
      throw ContactApiException(e);
    }
  }

  Future<ContactModel> addContact(Map<String, dynamic> payload) async {
    try {
      final response = await apiClient.dio.post('/users/add', data: payload);

      return ContactModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ContactApiException(e);
    }
  }

  Future<ContactModel> updateContact(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await apiClient.dio.put('/users/$id', data: payload);

      return ContactModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ContactApiException(e);
    }
  }

  Future<void> deleteContact(int id) async {
    try {
      await apiClient.dio.delete('/users/$id');
    } on DioException catch (e) {
      throw ContactApiException(e);
    }
  }
}
