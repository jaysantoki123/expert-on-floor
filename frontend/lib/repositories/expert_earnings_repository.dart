import 'dart:convert';
import '../core/exceptions/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../models/expert_earnings_model.dart';
import '../utils/api_constants.dart';

class ExpertEarningsRepository {
  final ApiClient _apiClient;

  ExpertEarningsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<ExpertEarningsData> getEarnings() async {
    final relativePath = ApiConstants.expertEarningsUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return ExpertEarningsData.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ServerException(body['message'] ?? 'Failed to load earnings data');
  }

  Future<List<PayoutMethodItem>> getPayoutMethods() async {
    final relativePath = ApiConstants.expertPayoutMethodsUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is List) {
      return (body['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => PayoutMethodItem.fromJson(e))
          .toList();
    }
    throw ServerException(body['message'] ?? 'Failed to load payout methods');
  }

  Future<PayoutMethodItem> addPayoutMethod(
    Map<String, dynamic> methodData,
  ) async {
    final relativePath = ApiConstants.expertPayoutMethodsUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.post(relativePath, body: methodData);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return PayoutMethodItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ValidationException(
      body['message'] ?? 'Failed to add payout method',
    );
  }

  Future<void> deletePayoutMethod(String id) async {
    final relativePath = ApiConstants.expertPayoutMethodItemUrl(id)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.delete(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ServerException(
        body['message'] ?? 'Failed to remove payout method',
      );
    }
  }

  Future<void> setDefaultPayoutMethod(String id) async {
    final relativePath = ApiConstants.expertPayoutMethodDefaultUrl(id)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.patch(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] != true) {
      throw ServerException(
        body['message'] ?? 'Failed to update primary payout method',
      );
    }
  }

  Future<WithdrawalResult> requestWithdrawal(
    double amount,
    String payoutMethodId,
  ) async {
    final relativePath = ApiConstants.expertWithdrawUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.post(
      relativePath,
      body: {
        'amount': amount,
        if (payoutMethodId.isNotEmpty) 'payoutMethodId': payoutMethodId,
      },
    );
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return WithdrawalResult.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ValidationException(
      body['message'] ?? 'Withdrawal request failed',
    );
  }

  Future<List<WithdrawalResult>> getWithdrawalsHistory() async {
    final relativePath = ApiConstants.expertWithdrawalsHistoryUrl
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is List) {
      return (body['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map(WithdrawalResult.fromJson)
          .toList();
    }
    throw ServerException(
      body['message'] ?? 'Failed to load withdrawal history',
    );
  }

  Future<PayoutReceiptData> getWithdrawalReceipt(String withdrawalId) async {
    final relativePath = ApiConstants.expertWithdrawalReceiptUrl(withdrawalId)
        .replaceFirst(ApiConstants.baseUrl, '');
    final response = await _apiClient.get(relativePath);
    final body = jsonDecode(response.body);
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return PayoutReceiptData.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw ServerException(
      body['message'] ?? 'Failed to load payout receipt',
    );
  }
}
