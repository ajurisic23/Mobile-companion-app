import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';

class ProfileService {
  ProfileService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<CanProfile>> fetchProfiles({
    required String host,
    required int port,
  }) async {
    final uri = ApiClient.buildUri(
      host: host,
      port: port,
      path: '/api/v1/profiles',
    );

    final response = await _apiClient.get(uri);
    final json = ApiClient.decodeJson(response);

    try {
      return CanProfile.listFromJson(json);
    } on FormatException catch (error) {
      throw NetworkException(NetworkFailureType.invalidResponse, cause: error);
    }
  }
}