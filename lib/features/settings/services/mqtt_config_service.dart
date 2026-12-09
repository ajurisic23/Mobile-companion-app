import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

class MqttConfigService {
  MqttConfigService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<MqttConfig> fetchConfig({
    required String host,
    required int port,
  }) async {
    final response = await _apiClient.get(
      _uri(host, port, '/api/v1/mqtt/config'),
    );

    return _parseConfig(response);
  }

  Future<MqttConfig> updateConfig({
    required String host,
    required int port,
    required MqttConfigUpdate update,
  }) async {
    final response = await _apiClient.put(
      _uri(host, port, '/api/v1/mqtt/config'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(update.toJson()),
    );

    return _parseConfig(response);
  }

  Future<MqttStatus> fetchStatus({
    required String host,
    required int port,
  }) async {
    final response = await _apiClient.get(
      _uri(host, port, '/api/v1/mqtt/status'),
    );

    return _parseStatus(response);
  }

  Uri _uri(String host, int port, String path) {
    return ApiClient.buildUri(host: host, port: port, path: path);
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

  MqttStatus _parseStatus(http.Response response) {
    final json = ApiClient.decodeJson(response);

    if (json is! Map<String, dynamic>) {
      throw const NetworkException(NetworkFailureType.invalidResponse);
    }

    try {
      return MqttStatus.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}
