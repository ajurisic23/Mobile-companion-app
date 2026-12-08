import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';

class MqttConfigService {
  MqttConfigService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<MqttConfig> fetchConfig({
    required String host,
    required int port,
  }) async {
    final response = await _apiClient.get(_configUri(host, port));

    return _parseConfig(response);
  }

  Future<MqttConfig> updateConfig({
    required String host,
    required int port,
    required MqttConfigUpdate update,
  }) async {
    final response = await _apiClient.put(
      _configUri(host, port),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(update.toJson()),
    );

    return _parseConfig(response);
  }

  Uri _configUri(String host, int port) {
    return ApiClient.buildUri(
      host: host,
      port: port,
      path: '/api/v1/mqtt/config',
    );
  }

  MqttConfig _parseConfig(http.Response response) {
    final json = ApiClient.decodeJson(response);

    if (json is! Map<String, dynamic>) {
      throw const NetworkException(NetworkFailureType.invalidResponse);
    }

    try {
      return MqttConfig.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}
