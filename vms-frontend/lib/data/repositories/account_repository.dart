import '../models/user_account.dart';
import '../services/api_client.dart';

/// Stateless repository for fetching the signed-in user's account profile.
class AccountRepository {
  AccountRepository({required this._apiClient});

  final ApiClient _apiClient;

  /// Fetches the current user from `GET /api/account`.
  Future<UserAccount> getAccount() async {
    final data = await _apiClient.get('/api/account');
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object from /api/account');
    }
    return UserAccount.fromJson(data);
  }
}
