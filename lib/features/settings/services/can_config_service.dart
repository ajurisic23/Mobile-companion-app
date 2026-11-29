import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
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
    final uri = ApiClient.buildUri(
      host: host,
      port: port,
      path: '/api/v1/can/$canPort/reader/config',
    );

    final response = await _apiClient.get(uri);
    final json = ApiClient.decodeJson(response);

    try {
      return CanReaderConfig.fromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}