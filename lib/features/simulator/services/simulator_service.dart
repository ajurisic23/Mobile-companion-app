import 'dart:convert';

import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/simulator/models/simulator_status.dart';

class SimulatorService {
  SimulatorService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<SimulatorStatus> fetchStatus({
    required String host,
    required int port,
  }) async {
    final response = await _apiClient.get(
      _uri(host, port, '/api/v1/simulator/status'),
    );
    final json = ApiClient.decodeJson(response);
    if (json is! Map<String, dynamic>) {
      throw const NetworkException(NetworkFailureType.invalidResponse);
    }
    try {
      return SimulatorStatus.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }

  Future<void> updateEnabled({
    required String host,
    required int port,
    required bool enabled,
  }) async {
    await _apiClient.put(
      _uri(host, port, '/api/v1/simulator/config'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'enabled': enabled}),
    );
  }

  Uri _uri(String host, int port, String path) {
    return ApiClient.buildUri(host: host, port: port, path: path);
  }
}