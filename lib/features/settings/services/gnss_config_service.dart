import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';

class GnssConfigService {
  GnssConfigService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<GnssStatus> fetchStatus({
    required String host,
    required int port,
  }) async {
    final response = await _apiClient.get(
      _uri(host, port, '/api/v1/gnss/status'),
    );

    return _parseStatus(response);
  }

  Future<GnssStatus> updateEnabled({
    required String host,
    required int port,
    required bool enabled,
  }) async {
    final response = await _apiClient.put(
      _uri(host, port, '/api/v1/gnss/config'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'enabled': enabled}),
    );

    return _parseStatus(response);
  }

  Uri _uri(String host, int port, String path) {
    return ApiClient.buildUri(host: host, port: port, path: path);
  }

  GnssStatus _parseStatus(http.Response response) {
    final json = ApiClient.decodeJson(response);

    if (json is! Map<String, dynamic>) {
      throw const NetworkException(NetworkFailureType.invalidResponse);
    }

    try {
      return GnssStatus.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}
