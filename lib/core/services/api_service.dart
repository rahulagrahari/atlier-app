import 'package:dio/dio.dart';

import '../auth/auth_provider.dart';
import '../constants.dart';
import '../../models/saved_url.dart';

class ApiService {
  final AuthProvider _auth;
  final _dio = Dio(BaseOptions(
    baseUrl: '${AppConstants.backendUrl}/api',
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ));

  ApiService(this._auth);

  Options get _authOptions => Options(
        headers: {'Authorization': 'Bearer ${_auth.token}'},
      );

  Future<List<SavedUrl>> getUrls({int limit = 50, int skip = 0}) async {
    final res = await _dio.get(
      '/urls',
      queryParameters: {'limit': limit, 'skip': skip},
      options: _authOptions,
    );
    return (res.data as List)
        .map((e) => SavedUrl.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SavedUrl> saveUrl(String url) async {
    final res = await _dio.post(
      '/urls',
      data: {'url': url},
      options: _authOptions,
    );
    return SavedUrl.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteUrl(String id) async {
    await _dio.delete('/urls/$id', options: _authOptions);
  }
}
