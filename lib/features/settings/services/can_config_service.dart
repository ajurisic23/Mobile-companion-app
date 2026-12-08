import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';

class CanConfigService {
  CanConfigService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<CanReaderConfig> fetchReaderConfig({
    required String host,
    required int port,
    required String canPort,
  }) async {
    final response = await _apiClient.get(_configUri(host, port, canPort));

    return _parseConfig(response);
  }

  Future<CanReaderConfig> updateReaderConfig({
    required String host,
    required int port,
    required String canPort,
    required CanConfigUpdate update,
  }) async {
    final response = await _apiClient.put(
      _configUri(host, port, canPort),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(update.toJson()),
    );

    return _parseConfig(response);
  }

  Uri _configUri(String host, int port, String canPort) {
    return ApiClient.buildUri(
      host: host,
      port: port,
      path: '/api/v1/can/$canPort/reader/config',
    );
  }

  CanReaderConfig _parseConfig(http.Response response) {
    final json = ApiClient.decodeJson(response);

    try {
      return CanReaderConfig.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}