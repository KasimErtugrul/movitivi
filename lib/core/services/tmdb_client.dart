import 'package:dio/dio.dart';

import '../config/env.dart';
import '../errors/app_exception.dart';

class TmdbClient {
  TmdbClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.themoviedb.org/3',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {
                'Authorization': 'Bearer ${Env.tmdbToken}',
                'accept': 'application/json',
              },
              queryParameters: {'language': Env.tmdbLanguage},
            ),
          );

  final Dio _dio;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      return res.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.from(e);
    }
  }
}
